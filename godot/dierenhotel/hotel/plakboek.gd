class_name Plakboek
extends RefCounted
## Het plakboek (2026-12-17, `.fanout/specs/godot/plakboek.md`): the game's first
## collection.  One sticker per minigame — earned when a turn of it is
## COMPLETED (`SpelCtx.taak_klaar`, and for the check-in's beds game
## `Hotel.wijs_bed`), so never before a right answer, never for opening a game,
## never after a miss or ⬅ Terug (rule R2) — with a silver rim at 3 completed
## turns and a gold rim at 6; and one sticker per guest, earned the moment that
## guest has a bed.
##
## The save field `s.plakboek = {spel: {<id>: <turns>}, gast: {<naam>: <kind>},
## nieuw: [<key>, ...]}`; a key is `spel:<id>` or `gast:<naam>`, and `nieuw`
## holds what was earned (a sticker or a new rim) since the album was last
## opened.  `null` is an album without a sticker yet (a new hotel writes it so,
## and keeps it so byte for byte).  The counting functions are static and take
## the save dictionary, so a test can hand them any `s`; only `beurt_klaar`,
## `ingecheckt` and `vier` touch the running hotel (`State.s`, sound, toast).
##
## Stars stay "for taking part" and coins "from maths": the album changes
## neither.  Everything it adds to the screen is decoration (`vier`).

const ZILVER := 3          ## completed turns for the silver rim
const GOUD := 6            ## ... and for the gold one
const SPEL := "spel:"
const GAST := "gast:"
## The check-in's beds game ends in `Hotel.wijs_bed`, not in `taak_klaar`.
const BEDDEN := "bedden"
## A short name for a game whose hotspot has no `label` (≤ 14 characters).
const KORT := {"bedden": "Bedden"}

# ------------------------------------------------------------------- lezen

## The album of `s`, or an empty one — never written back (a reader).
static func van(s: Dictionary) -> Dictionary:
	var p = s.get("plakboek", null)
	if typeof(p) == TYPE_DICTIONARY:
		return p
	return leeg()

static func leeg() -> Dictionary:
	return {"spel": {}, "gast": {}, "nieuw": []}

## The album of `s`, made when it is not there yet (a writer).
static func _eigen(s: Dictionary) -> Dictionary:
	var p = s.get("plakboek", null)
	if typeof(p) != TYPE_DICTIONARY:
		p = leeg()
		s["plakboek"] = p
	return p

## Does game `id` have a sticker: a registered game that is not a `stub` (the
## reference game) and not `vrij` (the paskamer, a game without maths)?
static func telt(id: String) -> bool:
	var def := Games.definitie(id)
	return not def.is_empty() and not bool(def.get("stub", false)) \
		and not bool(def.get("vrij", false))

## Every game with a sticker, in the order of `Games.lijst()`.
static func spellen() -> Array[String]:
	var uit: Array[String] = []
	for id in Games.lijst():
		if telt(id):
			uit.append(id)
	return uit

## Completed turns of game `id` in `s`.
static func beurten(s: Dictionary, id: String) -> int:
	return int((van(s)["spel"] as Dictionary).get(id, 0))

## 0 = not earned, 1 = the sticker, 2 = silver rim, 3 = gold rim.
static func graad(n: int) -> int:
	if n >= GOUD:
		return 3
	if n >= ZILVER:
		return 2
	return 1 if n >= 1 else 0

## The guests met: name -> kind, in the order they checked in.
static func gasten(s: Dictionary) -> Dictionary:
	return van(s)["gast"]

## The keys earned since the album was last opened.
static func nieuw(s: Dictionary) -> Array:
	return van(s)["nieuw"]

## Stickers earned: games with at least one completed turn, plus every guest.
static func verdiend(s: Dictionary) -> int:
	var n := gasten(s).size()
	for id in spellen():
		if beurten(s, id) >= 1:
			n += 1
	return n

## Stickers there are: every game, plus the guests met (the pool is no
## checklist — a guest not met yet is not in the album).
static func totaal(s: Dictionary) -> int:
	return spellen().size() + gasten(s).size()

## Stickers and rims together: what makes the ⭐ badge pop when it grows.
static func punten(s: Dictionary) -> int:
	var n := gasten(s).size()
	for id in spellen():
		n += graad(beurten(s, id))
	return n

## The game's pictogram: its hotspot's `icoon`, else its task card's.
static func icoon(id: String) -> String:
	var def := Games.definitie(id)
	var hs: Dictionary = def.get("hotspot", {})
	if not str(hs.get("icoon", "")).is_empty():
		return str(hs["icoon"])
	var tk = def.get("taak", {})
	if tk is Dictionary and not str(tk.get("icoon", "")).is_empty():
		return str(tk["icoon"])
	return "⭐"

## The game's short name: its hotspot `label`, else `KORT`, else its name.
static func kort(id: String) -> String:
	var def := Games.definitie(id)
	var hs: Dictionary = def.get("hotspot", {})
	if not str(hs.get("label", "")).is_empty():
		return str(hs["label"])
	if KORT.has(id):
		return str(KORT[id])
	return str(def.get("naam", id)).left(14)

static func kamer(id: String) -> String:
	return str(Games.definitie(id).get("kamer", ""))

## The pictogram of a key (`spel:<id>` / `gast:<naam>`), for the flight.
static func icoon_van(s: Dictionary, sleutel: String) -> String:
	if sleutel.begins_with(GAST):
		var soort := str(gasten(s).get(sleutel.substr(GAST.length()), ""))
		return str(Hotel.DIER_ICOON.get(soort, "🐾"))
	return icoon(sleutel.substr(SPEL.length()))

# ----------------------------------------------------------------- schrijven

## One more completed turn of `id` in `s`.  The key goes to `nieuw` when it
## gave a sticker or a new rim.  `{}` for a game without a sticker.
static func spel_klaar(s: Dictionary, id: String) -> Dictionary:
	if not telt(id):
		return {}
	var p := _eigen(s)
	var was := int((p["spel"] as Dictionary).get(id, 0))
	var nu := was + 1
	p["spel"][id] = nu
	var omhoog := graad(nu) > graad(was)
	var sleutel := SPEL + id
	if omhoog:
		_zet_nieuw(p, sleutel)
	return {"sleutel": sleutel, "beurten": nu, "graad": graad(nu),
		"eerste": was == 0, "omhoog": omhoog}

## Guest `g` has a bed: his sticker, once per name.  `{}` when he had it.
static func gast_klaar(s: Dictionary, g: Dictionary) -> Dictionary:
	var naam := _naam(g)
	if naam.is_empty():
		return {}
	var p := _eigen(s)
	if (p["gast"] as Dictionary).has(naam):
		return {}
	p["gast"][naam] = str(g.get("kind", ""))
	var sleutel := GAST + naam
	_zet_nieuw(p, sleutel)
	return {"sleutel": sleutel, "graad": 1, "eerste": true, "omhoog": true}

## The album was opened: nothing is new any more.
static func nieuw_weg(s: Dictionary) -> void:
	var p = s.get("plakboek", null)
	if typeof(p) == TYPE_DICTIONARY:
		p["nieuw"] = []

static func _zet_nieuw(p: Dictionary, sleutel: String) -> void:
	var lijst: Array = p["nieuw"]
	lijst.erase(sleutel)
	lijst.append(sleutel)

static func _naam(g: Dictionary) -> String:
	for k in ["naam", "name", "id"]:
		if not str(g.get(k, "")).is_empty():
			return str(g[k])
	return ""

# ------------------------------------------------------ het lopende hotel

## The end of a turn of game `id` in the running hotel (`SpelCtx.taak_klaar`).
##
## A room's cup (`Avontuur.beker`: every game of the room has its sticker, its
## silver or its gold rim) that this turn completed is said by the hotel at
## the next quiet moment.
static func beurt_klaar(id: String) -> Dictionary:
	var kamer_id := kamer(id)
	var beker_was := Avontuur.beker(State.s, kamer_id)
	var uit := spel_klaar(State.s, id)
	vier(uit)
	Hotel.avontuur_beker(kamer_id, beker_was)
	return uit

## The end of a check-in (`Hotel.wijs_bed`): the guest's sticker and a
## completed turn of the beds game, one sound for both.
static func ingecheckt(g: Dictionary) -> void:
	var gast := gast_klaar(State.s, g)
	var beker_was := Avontuur.beker(State.s, kamer(BEDDEN))
	var bed := spel_klaar(State.s, BEDDEN)
	Hotel.avontuur_beker(kamer(BEDDEN), beker_was)
	if bool(bed.get("omhoog", false)):
		vier(bed)
	elif bool(gast.get("omhoog", false)):
		vier(gast)

## A sticker or a new rim was earned: the sticker sound, and the ⭐ badge
## learns it from `Hotel.hud()` (the pictogram flies there when the world is
## `levendig`, `UiHud.ververs`).  The FIRST sticker of a game also says
## "✨ Nieuwe sticker!" — after the toast that may stand there now, which it
## never pushes away (`Ui.toast` replaces the toast on screen).
static func vier(uit: Dictionary) -> void:
	if not bool(uit.get("omhoog", false)):
		return
	Snd.sticker()
	if bool(uit.get("eerste", false)) and str(uit.get("sleutel", "")).begins_with(SPEL):
		toast_straks()
	Hotel.hud()

## The toast a moment later — a game often toasts right after its last
## answer, in the same frame — and only once the toast on screen has gone.
## It is dropped when the shell or the hotel changed in between (a test, a
## hotel switch), so it never lands in somebody else's screen.
const TOAST_WACHT := 0.35
const TOAST_POGINGEN := 4

static func toast_straks() -> void:
	# the layer by its id, not by itself: a lambda that holds a freed Control
	# makes the engine complain when the timer fires (a test's layer is gone)
	var laag := _laag_id()
	var s: Dictionary = State.s
	Econ.na(TOAST_WACHT, func() -> void: _toast_als_vrij(laag, s, TOAST_POGINGEN))

static func _laag_id() -> int:
	var laag = Ui.toastlaag
	return laag.get_instance_id() if laag != null and is_instance_valid(laag) else 0

static func _toast_als_vrij(laag: int, s: Dictionary, pogingen: int) -> void:
	if laag != _laag_id() or not is_same(s, State.s):
		return
	var rest := float(Ui.get("_toast_tijd")) if "_toast_tijd" in Ui else 0.0
	if rest > 0.0 and pogingen > 0:
		Econ.na(rest + 0.15, func() -> void: _toast_als_vrij(laag, s, pogingen - 1))
		return
	Ui.toast(UiTekst.PLAKBOEK_NIEUW, "happy")

# ------------------------------------------------------------------ opslag

## Every save passes `State.ontleed()`, and so this.  `had_veld`: the document
## carried the field at all.
##   * no field — a hotel from before the album: filled from what it knows.
##     Every game in `gespeeld` counts as 1 turn, every guest in the hotel is a
##     sticker, and the beds game once when there is a guest; all of it `nieuw`,
##     so the first opening shows a child's weeks of play popping in;
##   * `null` — an album without stickers yet: left exactly as it is;
##   * anything else — cleaned: whole numbers ≥ 1, names to kinds, the `nieuw`
##     keys that exist; a field of the wrong type is filled as if it were new.
static func normaliseer(d: Dictionary, had_veld: bool) -> void:
	var p = d.get("plakboek", null)
	if had_veld and p == null:
		return
	if typeof(p) != TYPE_DICTIONARY:
		d["plakboek"] = vul_aan(d)
		return
	var spel := {}
	var ruw_spel = p.get("spel", {})
	if typeof(ruw_spel) == TYPE_DICTIONARY:
		for k in (ruw_spel as Dictionary).keys():
			var v = ruw_spel[k]
			if (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT) and int(v) >= 1:
				spel[str(k)] = int(v)
	var gast := {}
	var ruw_gast = p.get("gast", {})
	if typeof(ruw_gast) == TYPE_DICTIONARY:
		for k in (ruw_gast as Dictionary).keys():
			gast[str(k)] = str(ruw_gast[k]) if ruw_gast[k] != null else ""
	var lijst: Array = []
	var ruw_nieuw = p.get("nieuw", [])
	if typeof(ruw_nieuw) == TYPE_ARRAY:
		for k in ruw_nieuw:
			var sleutel := str(k)
			var bestaat := (sleutel.begins_with(SPEL) and spel.has(sleutel.substr(SPEL.length()))) \
				or (sleutel.begins_with(GAST) and gast.has(sleutel.substr(GAST.length())))
			if bestaat and not lijst.has(sleutel):
				lijst.append(sleutel)
	d["plakboek"] = {"spel": spel, "gast": gast, "nieuw": lijst}

## The album of a hotel from before the album, from what its save knows.
static func vul_aan(d: Dictionary) -> Dictionary:
	var p := leeg()
	var gespeeld = d.get("gespeeld", {})
	if typeof(gespeeld) == TYPE_DICTIONARY:
		for k in (gespeeld as Dictionary).keys():
			p["spel"][str(k)] = 1
			(p["nieuw"] as Array).append(SPEL + str(k))
	var lijst = d.get("gasten", [])
	if typeof(lijst) == TYPE_ARRAY and not (lijst as Array).is_empty():
		if not (p["spel"] as Dictionary).has(BEDDEN):
			p["spel"][BEDDEN] = 1
			(p["nieuw"] as Array).append(SPEL + BEDDEN)
		for g in lijst:
			if typeof(g) != TYPE_DICTIONARY:
				continue
			var naam := _naam(g)
			if naam.is_empty() or (p["gast"] as Dictionary).has(naam):
				continue
			p["gast"][naam] = str(g.get("kind", ""))
			(p["nieuw"] as Array).append(GAST + naam)
	return p
