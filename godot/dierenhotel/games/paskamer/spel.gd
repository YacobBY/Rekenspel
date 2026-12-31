extends MiniGame
## paskamer — de paskamer van de Winkelstraat (games-d.md §5).
##
## The owner asked for "meer aanpassingsmogelijkheden in de minigames, zoals
## kleding of andere outfit-opties" (2026-09-24).  What an animal buys in the
## shops is its own (`State.kast_van`); here, in front of the big mirror, the
## child chooses what it wears.  One button per slot the animal owns something
## for — head, neck, body, back, paws, eyes, the ball (with more than four of
## them: three and "👉 Meer", which turns to the next three) — and every tap puts on the next piece
## of that slot, round to nothing and back.  The animal shows it at once and is
## pleased with itself.  No sum and no star: this is dressing up, not maths,
## and it costs nothing.  `⬅ Terug` (or the animal chip on the game bar, to
## dress the next one) ends it.

const KAMER := "winkels"
const SPIEGEL := "spiegelz"
const PLEK := Vector2(54, 92)      ## in front of the mirror
const KAART_ID := "pk_kaart"
const LEEG_ID := "pk_leeg"
const LEEG_S := 1.8
const KAART_HOOG := 30.0
const BLIJF_S := 1.5               ## how often he is kept at the mirror (upright phone)

const T_REGEL := "Wat trekt %s aan?"          ## 4 woorden
const T_LEEG := "nog niets gekocht"
const T_GEEN := "Geen"
## The picture of a slot when nothing is worn in it.
const SLOT_ICOON := {"hoofd": "🎩", "nek": "🧣", "poten": "👟", "ogen": "🕶️", "speel": "⚽",
	"lijf": "👕", "rug": "🎒"}
## Seven slots since 2026-12-28 and a strip of four: an animal with something
## for more than four of them shows three, and this button turns the page.
const T_MEER := "Meer"
const ICOON_MEER := "👉"
const PER_BLAD := 3

var _gast := ""
var _kaart = null
var _blad := 0                     ## which page of slots the card shows

func definitie() -> Dictionary:
	# `kan`: somebody with a bed owns something to put on (world.md §5.1: no
	# button that can do nothing).  Static: literals and autoloads only.
	var kan := func(s: Dictionary) -> bool:
		for g in s.get("gasten", []):
			if str(g.get("bed", "")).is_empty():
				continue
			for lijst in [g.get("kast", []), g.get("accessoires", [])]:
				if typeof(lijst) == TYPE_ARRAY and not (lijst as Array).is_empty():
					return true
		return false
	return {
		"naam": "Paskamer",
		"kamer": KAMER,
		"stub": false,
		"hotspot": {"obj": SPIEGEL, "icoon": "🪞", "label": "Paskamer", "hoog": 34},
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"kan": kan,
		# an upright phone stands closer: he and the big mirror, not the whole street
		"dichtbij": {"van": Vector2(24, 70), "tot": Vector2(70, 112), "hoog": 44.0},
		# dressing up is free play, no maths: the rekenwacht treats it as such
		"vrij": true,
	}

## Everyone with a bed, the ones with something in their wardrobe first.
func spelers() -> Array:
	var met: Array = []
	var zonder: Array = []
	for g in ctx.state.s["gasten"]:
		if str(g.get("bed", "")).is_empty():
			continue
		var id := str(g.get("id", ""))
		if ctx.state.kast_van(id).is_empty():
			zonder.append(id)
		else:
			met.append(id)
	return met + zonder

func start(_c: SpelCtx) -> void:
	var lijst := spelers()
	if lijst.is_empty():
		_meld_leeg()
		return
	var wil := ctx.voorkeur(lijst)
	_gast = wil if not wil.is_empty() else str(lijst[0])
	_blad = 0
	ctx.speelt(_gast)
	if ctx.state.kast_van(_gast).is_empty():
		_meld_leeg()
		return
	_begin()

func stop() -> void:
	_kaart = null
	_gast = ""

func _meld_leeg() -> void:
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "obj": SPIEGEL, "op": "aan",
		"x": PLEK.x - 18.0, "z": PLEK.y, "hoog": 20.0,
		"icoon": "🛍️", "tekst": T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _begin() -> void:
	if not await ctx.wacht_op(_gast, PLEK):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or _gast.is_empty():
		return
	_kaart_neer()
	_houd_bij_de_spiegel()

## A guest who waits starts to wander after a while (world.md §2.6).  On an
## upright phone the camera stands close to the mirror, and he walked out of the
## picture while the child was dressing him: there he is kept in front of it.
func _houd_bij_de_spiegel() -> void:
	var tel := 0
	while actief and not _gast.is_empty():
		if not await na(BLIJF_S):
			return
		if not Ui.staand() or _gast.is_empty():
			continue
		var d = World.dier(_gast)
		if d == null or d.kamer != KAMER or not (d.route as Array).is_empty() \
				or d.staat in ["sip", "blij", "eet", "slaap", "pose"]:
			continue
		tel += 1
		var thuis: bool = absf(d.x - PLEK.x) + absf(d.z - PLEK.y) <= 2.0
		var doel := PLEK
		if not (d.punten as Array).is_empty():
			doel = d.punten[(d.punten as Array).size() - 1]
		if doel.distance_to(PLEK) > 2.0 or (not thuis and d.staat != "loop") \
				or (thuis and d.staat == "wacht" and tel % 8 == 0):
			ctx.wereld.ga(_gast, PLEK.x, PLEK.y, "wacht")

## The slots this animal owns something for, in the fixed order.
func sloten() -> Array:
	var uit: Array = []
	for naam in ctx.state.kast_van(_gast):
		var slot := ArtGasten.slot_van(str(naam))
		if not slot.is_empty() and not uit.has(slot):
			uit.append(slot)
	var orde: Array = ArtGasten.SLOTEN
	uit.sort_custom(func(a, b) -> bool: return orde.find(a) < orde.find(b))
	return uit

## How many pages of slots the card has: one while they fit the strip.
func bladen() -> int:
	var n := sloten().size()
	return 1 if n <= Ui.MAX_KEUZES else int(ceil(float(n) / float(PER_BLAD)))

## The slots on the page the card shows now.
func sloten_nu() -> Array:
	var alle := sloten()
	if alle.size() <= Ui.MAX_KEUZES:
		return alle
	_blad = posmod(_blad, bladen())
	return alle.slice(_blad * PER_BLAD, (_blad + 1) * PER_BLAD)

## "👉 Meer": the next page of slots.
func meer() -> void:
	if _gast.is_empty() or bladen() <= 1:
		return
	_blad = posmod(_blad + 1, bladen())
	ctx.snd.tik()
	_kaart_neer()

## What the animal wears in `slot` now, "" for nothing.
func draagt(slot: String) -> String:
	for naam in World.accessoires(_gast):
		if ArtGasten.slot_van(str(naam)) == slot:
			return str(naam)
	return ""

func _kaart_neer() -> void:
	if not actief or _gast.is_empty():
		return
	var g: Dictionary = ctx.state.gast_van(_gast)
	var keuzes: Array = []
	var woorden: bool = Ui.staand() or Ui.balk_vorm() == "zij"
	for slot in sloten_nu():
		var nu := draagt(str(slot))
		var kl: Dictionary = ArtGasten.KLEDING.get(nu, {})
		var icoon := str(kl.get("icoon", SLOT_ICOON.get(slot, "✨")))
		var woord := T_GEEN if nu.is_empty() else str(kl.get("naam", nu)).split(" ")[-1]
		var s := str(slot)
		var lang := woord.substr(0, 1).to_upper() + woord.substr(1)
		# the panel of an upright phone has room for the word (two by two), and so
		# has the column of a phone on its side (one under the other); a strip that
		# floats shows the pictogram alone — once (until 2026-12-31 twice)
		keuzes.append({"id": "s_" + s, "icoon": icoon,
			"tekst": lang, "kort": lang if woorden else "",
			"titel": "trek iets anders aan", "kies": func(_id, _k) -> void: wissel(s)})
	if bladen() > 1:
		keuzes.append({"id": "meer", "icoon": ICOON_MEER, "tekst": T_MEER,
			"kort": T_MEER if woorden else "",
			"titel": "meer kleren", "kies": func(_id, _k) -> void: meer()})
	_kaart = ctx.ui.somkaart({"x": PLEK.x - 16.0, "z": PLEK.y, "kamer": KAMER}, "", {
		"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": "🪞",
		"regel": T_REGEL % str(g.get("naam", "")), "keuzes": keuzes, "dier": _gast,
		"titel": "de paskamer", "keuze_titel": "kies wat het dier draagt"})
	_meld()

## `<id>=<rect>` of the strip, for tools/speel.js (web export only).
func _meld() -> void:
	if not OS.has_feature("web"):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not actief:
		return
	var spot := Hits.spot(KAART_ID + "_keuzes")
	if spot != null and is_instance_valid(spot.knoop):
		print("[probe] ", KAART_ID + "_keuzes", "=", (spot.knoop as Control).get_global_rect())
		print("[probe] paskamer draagt=", World.accessoires(_gast))

## One tap on a slot: the next piece of that slot the animal owns, or nothing
## after the last one.
func wissel(slot: String) -> void:
	if _gast.is_empty():
		return
	var eigen: Array = []
	for naam in ctx.state.kast_van(_gast):
		if ArtGasten.slot_van(str(naam)) == slot:
			eigen.append(str(naam))
	if eigen.is_empty():
		return
	var nu := draagt(slot)
	var i := eigen.find(nu)
	var volgende := "" if i == eigen.size() - 1 else str(eigen[i + 1])
	if volgende.is_empty():
		ctx.wereld.accessoire(_gast, nu, false)
	else:
		ctx.wereld.accessoire(_gast, volgende)
	ctx.snd.kleed(not volgende.is_empty())
	var d = World.dier(_gast)
	if d != null:
		World.pose(_gast, "blijA" if not volgende.is_empty() else "kijk", 8)
		if not volgende.is_empty():
			ctx.wereld.spetter(KAMER, d.x, d.z, ArtEffect.STER_N, ArtEffect.STER_KL[0], true, 14.0)
	State.bewaar()
	_kaart_neer()
