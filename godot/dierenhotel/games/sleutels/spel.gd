extends MiniGame
## HET SLEUTELBORD — games-a.md §4, architecture.md §12.2 row `sleutels`.
##
## Aan de balie staat een gast met een sleutellabel; aan de wand hangt een rij
## nummerplaatjes waarvan er een of twee leeg zijn.  Je hangt de sleutel op het
## goede haakje, de gast loopt naar zijn eigen kamer en boven zijn deur in de
## gang komt een 💡-plaatje.
##
## Wat uit de HTML-versie is overgenomen en wat niet:
##
##  * De generator is bevroren (F1) en staat in `Sommen.Sleutels`; dit spel
##    rekent zelf niets uit.  Het is het enige spel van groep A met toeval, en
##    dat toeval is volledig gezaaid (`dag*7919 + N*131 + band*17 + ronde*8191 + 1`).
##  * `opbouw()` mat in de browser de echte DOM-maten op (`sl_kaart`, `sl_tag`,
##    `sl_key`, elke `sl_h<i>`) en koos daarna een van vier opstellingen.  Hier
##    kiest `_opbouw()` diezelfde vier opstellingen vóór de eerste tekenbeurt,
##    uit de kadermaat en `Control.get_combined_minimum_size()` — synchroon, dus
##    er is geen beeld waarin de rij nog verkeerd staat.
##  * De plek van het sleutelbord komt uit `Rooms` (de receptie is verbouwd:
##    de balie staat langs de achterwand, de deur zit linksboven), nooit uit een
##    getal in dit bestand.  De rij hangt op de diepte van het bord (`x + z`
##    blijft gelijk), dus ze staat waterpas op het scherm en houdt haar plek in
##    de tekenvolgorde.
##  * Het wolkje en de sleutel hangen aan de gast zodra hij aan de balie staat
##    (`volg` + zijn eigen plaatrechthoek), zodat de knoppenlaag precies weet
##    wat ze vrij moet laten; loopt hij nog door een andere kamer, dan wachten
##    ze op de balieplek in plaats van met hem mee te verhuizen — een hotspot in
##    een andere kamer is onzichtbaar, en onzichtbaar betekent ongemeten.
##  * Een misser helpt niet (eigenaar 2026-09-24: "Nee geef geen hulp na
##    fouten.  Kinderen moeten zelf leren rekenen").  Een fout getal of een
##    sleutel op het verkeerde haakje: de gast aan de balie is even sip met
##    `🔄 Nog een keer`, het haakje wiebelt, de sleutel glijdt terug — en er
##    licht geen buurman op, er komt geen buurlijntje, geen wolkje met
##    `kijk bij de buren` en geen buurvrouw Els met spookcijfers.  De vaste
##    regel (`HULP_KIES` bij de vraag, `HULP_HANG` bij het hangen) staat er
##    vanaf het begin en verandert na een misser niet.

# ------------------------------------------------------------------ constanten

const TAAK := "sleutels"
const DROP := "haak"              ## de naam die een gesleepte sleutel draagt
const KAART := "sl_kaart"         ## id van de vraagkaart, ook in de test

const WACHT_LEEG := 1.9           ## geen gasten: het spel sluit zichzelf
const WACHT_AF := 2.6             ## het 💤-wolkje van de weglopende gast
const WACHT_EIND := 3.4           ## nagenieten in de gang
const WACHT_KADER := 0.22         ## kader veranderd -> opnieuw indelen

const DIER_HOOG := 28.0           ## de gasten zijn 23-28 voxels hoog
const GAT := 4.0                  ## lucht tussen kaart en rij (games-a.md §4.4)
const KNOP := 48.0                ## een plaatje is een tikdoel
const STAP_MIN := 53.0            ## minstens zoveel css-px tussen twee plaatjes
const WAND_AF := 1.5              ## `wand`: zo ver staat een plaatje vóór de muur
const BORD_ONDER := 6.0           ## het sleutelbord hangt van 6 ...
const BORD_BOVEN := 18.0          ## ... tot 18 voxels hoog (`ArtDecor.sleutelbord`)
const LATEI := 4.0                ## de latei boven een deuropening
const GAT_WAND := 1.0             ## lucht rond bord en deur, in voxels
const RAND := 6.0                 ## lucht tot de kaderrand (Hits.RAND)
## Het lage-kaderbreekpunt van architecture.md §4.5: onder deze hoogte klapt de
## schil zelf al in en heeft de kaart geen plek meer bóven de rij.
const LAAG_KADER := 450.0

## K1 (PLAN.md): de beurt is er twee.  Eerst kiest het kind het getal uit vier
## knoppen, en pas dáárna hangt het de sleutel op.  De sleutel draagt vóór het
## antwoord geen getal (`aantal: 0` maakt hem via `UiBron._get_drag_data` ook
## niet sleepbaar), dus er valt niets weg te lezen.  Elke kindertekst staat hier
## als `const` — de tekstkeuring leest de bron (HOTEL.md §9).
const STAP_KEY := "stap"          ## de sleutel in `ctx.data()` voor de fase
const STAP_REKEN := "reken"       ## de stap van de vier getalknoppen
const STAP_HANG := "hang"         ## de stap van het lege haakje

const VRAAG_MIST := "Welk nummer mist er?"                 ## 4 woorden / 20 tekens
const VRAAG_MIST_KAMER := "Welk kamernummer mist er?"     ## 4 / 26, de kamers-variant
const VRAAG_WACHT := "%s wacht op zijn sleutel"           ## 5 / 32 met "Stampertje"
const TITEL_HANG := "Hang %d op het lege haakje"          ## 6 / 27 met 30
const TITEL_KRIJGT := "%s krijgt nummer %d"               ## 5 / 28 met "Stampertje"
const HULP_KIES := "tel met de sprongen mee"              ## 4 / 23
const HULP_HANG := "sleep of tik het lege haakje"         ## 6 / 28
const KIES_WOLK := "kies eerst het getal"                 ## 4 / 20
const WOLK_KORT := 1.6            ## zo lang staat een kort wolkje (K1 punt 7)
## Zo dicht bij zijn wachtplek aan de balie staat een gast er al (de HTML: 8
## voxels manhattan); verder weg loopt hij eerst het laatste stukje.
const BALIE_MARGE := 6.0
## On an upright phone (`Ui.staand`, 2026-12-22) the camera stands close to the
## wall of the key board (`definitie().dichtbij`): there the plates hang ON the
## wall beside the board (`wand`), and the guest waits right under them instead
## of at the far end of the lobby.
## (2026-12-29: the board moved from z 84 to z 52, into the room's core; he
## stands in front of it to the left, so that he covers none of it.)
const GAST_STAAND := Vector2(30, 84)
const SLEUTEL_STAAND := Vector2(34, 42)   ## his key: on the free floor right of him, always there
const LETTER_STAAND := 21                 ## the number on a plate ...
const LETTER_STAAND_DRIE := 16            ## ... of three digits
const BLIJF_STAAND := 0.5    ## upright: before he has gone two steps
const BLIJF_S := 1.5

# --------------------------------------------------------------------- staat

var _p: Dictionary = {}           ## de opdracht (Sommen.Sleutels.maak_opdracht)
var _gasten: Array = []           ## de gasten met een bed, in check-in volgorde
var _kaart = null                 ## Ui.Kaart
var _licht := -1                  ## het plaatje dat is aangetikt
var _lay: Dictionary = {}         ## de laatst gekozen opstelling
var _bord_plek: Dictionary = {}   ## de plek van het sleutelbord, uit Rooms
var _kader_af: Callable           ## opzegging van ctx.ui.op_kader
var _kader_teller := 0            ## ontdubbelt de kaderwachters
var _af := false                  ## de ronde is uitgespeeld
var _wacht := ""                  ## de gast op wie het bord wacht, "" = hij staat er
var _wacht_nr := 0                ## ontdubbelt de wachters

# ---------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	return {
		"naam": "Het sleutelbord",
		"kamer": "receptie",
		"hotspot": {"obj": "sleutelbordz", "icoon": "🔑", "label": "Sleutels",
			"hoog": 13, "dz": 6},
		# an upright phone: the left wall from the key board to the back corner
		"dichtbij": {"van": Vector2(0, 11), "tot": Vector2(14, 116), "hoog": 42.5},
		"unlock": func(n: int, _band: int) -> bool: return n >= 2,
		"taak": {"id": TAAK, "icoon": "🔑", "tekst": "Hang de sleutels op",
			"kamer": "receptie", "prio": 5,
			"wanneer": func(s: Dictionary) -> bool:
				return (s["gasten"] as Array).size() >= 2},
	}

# ------------------------------------------------------------- levenscyclus

func start(_c: SpelCtx) -> void:
	_licht = -1
	_af = false
	_wacht = ""
	_bord_plek = _zoek_bord()
	_gasten = _gasten_met_bed()
	if _gasten.is_empty():
		_geen_gasten()
		return
	var d := ctx.data()
	var n: int = ctx.state.n_gasten()
	var band: int = ctx.state.band()
	var dag := int(ctx.state.s["dag"])
	var ronde := int(d.get("ronde", 0))
	d["ronde"] = ronde
	var sig := Sommen.Sleutels.handtekening(n, clampi(band, 3, 5), dag, ronde)
	var oud = d.get("bord", null)
	# The animal the child picked on the game bar gets the first key (owner,
	# 2026-09-23).  A board he already had his key on goes on as it was; any
	# other board is simply not finished, and the same board is laid out again
	# with his key first — the frozen core seeds it on day, N, band and round,
	# never on who holds the keys.
	var wil := ctx.voorkeur(spelers())
	# An open question that had a miss comes back UNCHANGED after any exit —
	# another day, another hotel size or band, a new round, or the game bar's
	# animal switch (wave 2, R2): the board of that key goes on as it was.
	if open_vraag(oud):
		pass
	elif typeof(oud) != TYPE_DICTIONARY or str((oud as Dictionary).get("sig", "")) != sig \
			or bool((oud as Dictionary).get("klaar", false)) or not _gasten_kloppen(oud) \
			or (not wil.is_empty() and not _had_zijn_beurt(oud, wil)):
		var mee: Array = _gasten_vanaf(wil).slice(0,
			int(Sommen.Sleutels.MAXBLANCO.get(clampi(band, 3, 5), 2)))
		d["bord"] = Sommen.Sleutels.maak_opdracht(n, band, dag, mee, ronde)
	_p = d["bord"]
	if int(_p.get("t0", 0)) == 0:
		_p["t0"] = Time.get_ticks_msec()
	# K1: een oude save zonder de twee stappen hervat in de reken-stap; een
	# `hang` zonder gekozen getal is onbestaanbaar en valt terug.
	if not _p.has(STAP_KEY) or str(_p.get(STAP_KEY, "")).is_empty():
		_p[STAP_KEY] = STAP_REKEN
	if _stap() == STAP_HANG and _gekozen() <= 0:
		_p[STAP_KEY] = STAP_REKEN
	ctx.speelt(str(_sleutel_nu().get("gast", "")))
	_kader_af = ctx.ui.op_kader(_op_kader)
	_haal_gast()                      # het bord komt als zijn gast aan de balie staat
	print("[probe] spel=start id=", ctx.id, " band=", band, " borden=", _borden().size(),
		" sleutels=", _sleutels().size(), " opbouw=", _lay.get("modus", ""))


## Geen enkele gast heeft een bed: één wolkje op het sleutelbord en het spel
## sluit zichzelf.  Nooit een foutmelding, nooit een dood scherm.
func _geen_gasten() -> void:
	ctx.ui.wolk({"id": "sl_leeg", "kamer": ctx.kamer,
		"x": _bord_plek.get("x", 0.0), "z": _bord_plek.get("z", 0.0), "hoog": 26.0,
		"icoon": "🛏", "tekst": "nog geen gasten", "klas": "hulp", "prio": 10})
	if not await na(WACHT_LEEG):
		return
	ctx.ui.wolk_weg("sl_leeg")
	ctx.sluit()


func stop() -> void:
	if _kader_af.is_valid():
		_kader_af.call()
		_kader_af = Callable()
	# wie nog met zijn sleutellabel aan de balie stond gaat terug naar zijn
	# eigen kamer en in bed: het hotel blijft opgeruimd achter
	for s in _sleutels():
		if not bool((s as Dictionary).get("op", false)):
			_naar_kamer(str((s as Dictionary).get("gast", "")), false)
	ctx.hotspots.laat()
	if not _p.is_empty():
		State.bewaar()
	Hotel.render()
	print("[probe] spel=stop id=", ctx.id, " klaar=", bool(_p.get("klaar", false)))

# ------------------------------------------------------------------ de gasten

## `gastenMetBed()` — alle gasten met een bed én een kamer, in de volgorde van
## de savegame (dat is de check-in volgorde, A1 §13 Q-X2-4).
func _gasten_met_bed() -> Array:
	var uit: Array = []
	for g in ctx.state.s["gasten"]:
		var gast: Dictionary = g
		if not str(gast.get("bed", "")).is_empty() and not str(gast.get("kamer", "")).is_empty():
			uit.append(gast)
	return uit


## Wie een sleutel mag krijgen als het kind zelf het dier kiest (de spelbalk):
## elke gast met een bed en een kamer, in check-in volgorde.
func spelers() -> Array:
	var uit: Array = []
	for g in _gasten_met_bed():
		uit.append(str((g as Dictionary).get("id", "")))
	return uit


## De gasten met een bed, beginnend bij `id` en dan rond in check-in volgorde:
## het gekozen dier krijgt de eerste sleutel, de volgende de tweede.  Zonder
## keuze gewoon de check-in volgorde, zoals altijd.
func _gasten_vanaf(id: String) -> Array:
	var i := -1
	for k in _gasten.size():
		if str((_gasten[k] as Dictionary).get("id", "")) == id:
			i = k
			break
	if i <= 0:
		return _gasten.duplicate()
	return _gasten.slice(i) + _gasten.slice(0, i)


## A saved board whose key in hand was already answered wrong at least once —
## on the strip or on a hook — and whose guests are all still there: it may
## not be swapped for a fresh board (R2).
func open_vraag(p) -> bool:
	if typeof(p) != TYPE_DICTIONARY or bool((p as Dictionary).get("klaar", false)) \
			or not _gasten_kloppen(p):
		return false
	var lijst: Array = (p as Dictionary).get("sleutels", [])
	var nu := int((p as Dictionary).get("nu", 0))
	if nu < 0 or nu >= lijst.size():
		return false
	return int((lijst[nu] as Dictionary).get("mis", 0)) > 0


## Hing de sleutel van `id` op dit bord al, of zit hij nu in de hand?  Dan had
## dat dier zijn beurt en gaat het bord gewoon verder.
func _had_zijn_beurt(p, id: String) -> bool:
	if typeof(p) != TYPE_DICTIONARY:
		return false
	var lijst: Array = (p as Dictionary).get("sleutels", [])
	var nu := int((p as Dictionary).get("nu", 0))
	for k in lijst.size():
		if str((lijst[k] as Dictionary).get("gast", "")) == id:
			return k <= nu
	return false


## Staan de gasten van deze opdracht er nog (niet uitgecheckt)?
func _gasten_kloppen(p) -> bool:
	if typeof(p) != TYPE_DICTIONARY:
		return false
	var lijst: Array = (p as Dictionary).get("sleutels", [])
	if lijst.is_empty():
		return false
	for s in lijst:
		var g: Dictionary = ctx.state.gast_van(str((s as Dictionary).get("gast", "")))
		if g.is_empty() or str(g.get("bed", "")).is_empty() or str(g.get("kamer", "")).is_empty():
			return false
	return true


## De gast van de huidige sleutel komt naar de balie, en pas als hij daar
## staat komt zijn vraag (eigenaar, 2026-09-23: "Zorg dat de minigame pas
## begint wanneer het dier er is").  Zolang hij door het hotel loopt staat er
## niets van het bord: het hotelwolkje "komt eraan" hangt bij de deur, met de
## balk en `👀 Volg` (`ctx.wacht_op`).  Staat hij er al — binnen
## `BALIE_MARGE` van zijn plek — dan komt de vraag meteen.  Dat geldt voor
## elke sleutel: na een opgehangen sleutel komt de volgende gast naar voren.
func _haal_gast() -> void:
	var s := _sleutel_nu()
	var id := str(s.get("gast", ""))
	if s.is_empty() or ctx.state.gast_van(id).is_empty():
		_wacht = ""
		_teken()
		return
	_wacht = id
	_wacht_nr += 1
	var mijn := _wacht_nr
	var plek := _balieplek()
	if not ctx.is_er(id, plek, BALIE_MARGE):
		_teken()                      # de vorige vraag gaat weg terwijl hij loopt
	var _er: bool = await ctx.wacht_op(id, plek, {"marge": BALIE_MARGE})
	if not actief or mijn != _wacht_nr:
		return
	_wacht = ""
	_teken()
	_houd_bij_het_bord(mijn)

## Upright the guest stays where he waits, right under the row, until his key
## hangs: the camera shows only this corner of the lobby.
func _houd_bij_het_bord(mijn: int) -> void:
	var tel := 0
	while actief and mijn == _wacht_nr:
		if not await na(BLIJF_STAAND if Ui.staand() else BLIJF_S):
			return
		if mijn != _wacht_nr or _sleutel_nu().is_empty():
			return
		if not Ui.staand():
			continue
		tel += 1
		var id := str(_sleutel_nu().get("gast", ""))
		var d = World.dier(id)
		if d == null or d.kamer != ctx.kamer or not (d.route as Array).is_empty() \
				or str(d.staat) in ["sip", "blij", "eet", "slaap", "pose"]:
			continue
		var plek := _balieplek()
		if _dwaalt(d, plek, tel):
			ctx.wereld.ga(id, plek.x, plek.y, "wacht")

## Should he be sent (back) to his place?  Upright (`Ui.staand`) he may not
## stroll off at all — a waiting guest does after sixteen seconds (world.md §2.6),
## a sulking one right after his sulk: he is called back while he still walks,
## and every eight seconds told again to wait.
func _dwaalt(d, plek: Vector2, tel: int) -> bool:
	var doel := plek
	if not (d.punten as Array).is_empty():
		doel = d.punten[(d.punten as Array).size() - 1]
	var thuis: bool = absf(d.x - plek.x) + absf(d.z - plek.y) <= 2.0
	return doel.distance_to(plek) > 2.0 or (not thuis and str(d.staat) != "loop") \
		or (thuis and str(d.staat) == "wacht" and tel % 16 == 0)

## Het dier gaat naar zijn eigen kamer en kruipt in bed.
func _naar_kamer(gast_id: String, blij: bool) -> void:
	var g: Dictionary = ctx.state.gast_van(gast_id)
	if g.is_empty():
		return
	if not str(g.get("kamer", "")).is_empty() and not str(g.get("bed", "")).is_empty():
		ctx.wereld.slaap(gast_id, str(g["kamer"]), str(g["bed"]))
		g["waar"] = g["kamer"]
		if blij:
			ctx.wereld.mood(gast_id, "blij")
	else:
		ctx.wereld.solo(gast_id, "blij")
	ctx.wereld.vuil()

# ------------------------------------------------------------- de opdracht

func _borden() -> Array:
	return _p.get("borden", [])


func _sleutels() -> Array:
	return _p.get("sleutels", [])


func _sleutel_nu() -> Dictionary:
	var lijst := _sleutels()
	var nu := int(_p.get("nu", 0))
	return {} if nu < 0 or nu >= lijst.size() else lijst[nu]


## Het bord in beeld: dat van de huidige sleutel, of het laatste als alles op is.
func _bord_nu() -> Dictionary:
	var borden := _borden()
	if borden.is_empty():
		return {}
	var s := _sleutel_nu()
	if not s.is_empty():
		return borden[clampi(int(s.get("bord", 0)), 0, borden.size() - 1)]
	return borden[borden.size() - 1]


func _haken(b: Dictionary) -> Array:
	return b.get("haken", [])


func _drie_cijfers(b: Dictionary) -> bool:
	# a row counting back (eind groep 4, 2026-11-15) starts on its biggest number
	var van := int(b.get("van", 0))
	return maxi(van, van + (int(b.get("n", 0)) - 1) * int(b.get("stap", 1))) >= 100


## `nrTekst` — hoe je één plaatje noemt.
func _nr_tekst(w: int) -> String:
	return "kamer %d" % w if str(_p.get("variant", "")) == "kamers" else "nummer %d" % w


## Wat de voorleesstem van een kamernummer maakt.
func _verdieping(w: int) -> String:
	@warning_ignore("integer_division")
	return "kamer %d, verdieping %d, kamer %d" % [w, w / 100, w % 100]


## De rij zoals je hem in je schrift schrijft: `5, 10, __, 20, 25`.
## K1: het actieve gat — het meest linkse lege haakje — is het enige `__`;
## een gat dat later komt blijft een `?`, want daar is nu nog niets aan.
func _rij_tekst(b: Dictionary) -> String:
	var haken := _haken(b)
	var gat := -1
	for i in haken.size():
		if _is_leeg(haken[i]):
			gat = i
			break
	var stuks: Array[String] = []
	for i in haken.size():
		var haak: Dictionary = haken[i]
		if not _is_leeg(haak):
			stuks.append(str(int(haak.get("w", 0))))
		elif i == gat:
			stuks.append("__")
		else:
			stuks.append("?")
	var label := str(b.get("label", ""))
	return ("%s: " % label if not label.is_empty() else "") + ", ".join(stuks)


func _is_leeg(h: Dictionary) -> bool:
	return bool(h.get("blanco", false)) and str(h.get("sleutel", "")).is_empty()


# ------------------------------------------------------- de twee stappen (K1)

## De fase van deze beurt: `"reken"` (kies het getal) of `"hang"` (hang hem op).
func _stap() -> String:
	return STAP_HANG if str(_p.get(STAP_KEY, STAP_REKEN)) == STAP_HANG else STAP_REKEN


func _gekozen() -> int:
	return int(_p.get("gekozen", 0))


## Het actieve gat: het meest linkse lege haakje van het huidige bord (K1).
## De bevroren kern legt de sleutels in blanco-volgorde aan, dus dit is ook het
## haakje van de sleutel die nu in de hand zit.
func _gat_nu() -> int:
	var haken := _haken(_bord_nu())
	for i in haken.size():
		if _is_leeg(haken[i]):
			return i
	return -1


## De twee buren van het gat die het kind WERKELIJK ziet: de plaatjes links en
## rechts ervan.  De kern zet geen twee gaten naast elkaar, dus dit zijn altijd
## de getallen die op het bord staan — precies wat `Afleiders` als `liever` wil.
func _buren_zichtbaar(gat: int) -> Array[int]:
	var haken := _haken(_bord_nu())
	var uit: Array[int] = []
	if gat - 1 >= 0 and gat - 1 < haken.size():
		uit.append(int((haken[gat - 1] as Dictionary).get("w", 0)))
	if gat + 1 >= 0 and gat + 1 < haken.size():
		uit.append(int((haken[gat + 1] as Dictionary).get("w", 0)))
	return uit


## Het plafond van de band: 20, 100 of 1000 (de kern kent dezelfde cijfers).
func _plafond() -> int:
	return int(Sommen.Sleutels.PLAFOND.get(clampi(int(_p.get("band", 3)), 3, 5), 20))


## Het cijferbudget van het antwoordvakje: drie pas als de rij die haalt.
func _cijfers() -> int:
	var b := _bord_nu()
	return 3 if (not b.is_empty() and _drie_cijfers(b)) else 2


## Eén vaste regel per stap (K1 punt 5 en B4), die er vanaf het begin staat:
## "tel met de sprongen mee" bij de vraag, "sleep of tik het lege haakje" bij
## het hangen.  Een misser verandert hem niet (eigenaar 2026-09-24).
func _hulp_tekst() -> String:
	var s := _sleutel_nu()
	if s.is_empty():
		return ""
	if _stap() == STAP_REKEN:
		# Een staand scherm met een laag paneel (de staande tablet: 198 hoog, de
		# S23 in een tab heeft 218): met deze vierde regel erbij past de lei niet
		# meer in de som en viel de kaart terug op vier knoppen in kleine letters
		# (2026-12-28).  Daar wijkt de regel voor de lei.
		if Ui.staand() and Ui.antwoord_wijze() != Antwoord.KNOP \
				and Ui.paneel_rect().size.y < PANEEL_MET_HULP:
			return ""
		return HULP_KIES
	return HULP_HANG

## Vanaf deze paneelhoogte passen vraag, wachtregel, rij met lei EN hulpregel.
const PANEEL_MET_HULP := 212.0


## Een kort wolkje op de plek van de gast: de vervanger van de lege
## `Ui.spreek()` (K1 punt 7).  Zelfde id, dus hij staat nooit dubbel.
func _kort_wolkje(id: String, tekst: String, klas: String) -> void:
	var s := _sleutel_nu()
	if s.is_empty():
		return
	var gast := str(s.get("gast", ""))
	var punt := _gast_punt(gast, _balieplek())
	ctx.ui.wolk({"id": id, "kamer": ctx.kamer, "hoog": 46.0, "prio": 13,
		"x": punt["x"], "z": punt["z"], "icoon": "🔑", "tekst": tekst,
		"klas": klas, "volg": _volg_gast(gast)})
	if not await na(WOLK_KORT):
		return
	ctx.ui.wolk_weg(id)
	ctx.wereld.vuil()

# ------------------------------------------------------- plekken uit Rooms

## Elke plek is een breuk van de kamer (`Rooms.plek` / `Rooms.hoogte`), zodat
## niets hier een voxelgetal van de receptie hard neerzet.
func _plek(fx: float, fz: float) -> Vector2:
	var p := Rooms.plek(ctx.kamer, fx, fz)
	return Vector2(float(p.get("x", 0.0)), float(p.get("z", 0.0)))


## Where the guest of the key in hand waits on this screen.
func _balieplek() -> Vector2:
	if Ui.staand():
		return GAST_STAAND
	# A lying phone (2026-12-29): the card stands against the left edge and its
	# strip beside it, on the floor in the front of the lobby — where he waited.
	# There he waits at the desk itself, between the row and the strip — seven
	# voxels nearer the counter than the check-in's place, so that his paws stay
	# over the band the strip takes (measured on 740 x 360: 4.7 units too low).
	if ctx.wereld.kader_rect().size.y < LAAG_KADER:
		var b: Dictionary = Hotel.balieplek()
		if b.has("x"):
			return Vector2(float(b["x"]), float(b["z"]) - 7.0)
	return _plek(0.75, 0.85)


func _hoog(f: float) -> float:
	return float(Rooms.hoogte(ctx.kamer, f))


## Waar het sleutelbord hangt — uit `Rooms`, nooit uit een getal hier.  Valt de
## kamer ooit zonder bord, dan blijft het midden van de wand over.
func _zoek_bord() -> Dictionary:
	var stuk: Dictionary = ctx.wereld.mik("sleutelbordz", ctx.kamer)
	if not stuk.is_empty():
		return {"x": float(stuk.get("x", 0.0)), "z": float(stuk.get("z", 0.0))}
	var mid := _plek(0.625, 0.625)
	return {"x": mid.x, "z": mid.y}


func _bord_som() -> float:
	return float(_bord_plek.get("x", 0.0)) + float(_bord_plek.get("z", 0.0))


## De plek van haakje `i`.  De diepte `x + z` blijft die van het sleutelbord:
## de rij staat waterpas op het scherm en houdt haar plek in de tekenvolgorde.
## Het eerste plaatje hangt één stap naast het bord, zodat geen plaatje binnen
## `Hits.VLAK_NABIJ` van een meubelstuk komt en er dus aan vast gaat plakken.
##
## Past de hele rij niet op één regel (een kader dat smaller is dan vijf
## tikdoelen naast elkaar), dan zakt wat overblijft één band lager in plaats van
## dat de knoppenlaag er één plaatje uit tilt: elk plaatje blijft 48 x 48 en de
## volgorde blijft leesbaar.  De HTML kende dat niet — daar viel de rij uit
## elkaar.
func _haak_plek(i: int, dx: float, y: float, schuif: float, per_regel := 0) -> Dictionary:
	var breed := maxi(1, per_regel if per_regel > 0 else i + 1)
	@warning_ignore("integer_division")
	var regel := i / breed
	var kol := i % breed
	var x: float = float(_bord_plek.get("x", 0.0)) + schuif + dx * float(kol + 1)
	return {"x": x, "z": _bord_som() - x, "y": y - float(regel) * _band_in_voxels()}


## Een ruim LIGGEND kader (tablet, computer: de korte zijde minstens 600, breder
## dan hoog): daar hangt de rij aan de muur (`wand`) en blijft de kaart bij het
## bord in plaats van in de rekenbalk.  Zou ze tussen twee stappen de balk in
## gaan — de vraag met haar vier knoppen past er niet in, de ophangkaart wél —
## dan krimpt de wereld, past de rij niet meer tussen bord en deur en springen
## de haakjes van de muur naar een rij bovenin.  Staand gaan beide kaarten de
## balk in: de wereld is dan in beide stappen even groot, en naast de muurrij
## is voor een zwevende kaart geen plek.
func _ruim() -> bool:
	var k: Vector2 = ctx.wereld.kader_rect().size
	return UiThema.ruim_van(k) and k.x >= k.y

## Does the card go into the maths bar?  Not on a roomy lying frame (above), and
## not on a phone on its side either (2026-12-17): there the bar is a COLUMN
## that takes a third of the width, and the row of hooks needs that width — the
## card floats beside the row as it always did on such a frame (`naast`).
func _in_balk() -> bool:
	return not _ruim() and UiThema.balk_vorm(ctx.wereld.kader_rect().size) != "zij"


## Eén knoppenband (52 units) uitgedrukt in voxelhoogte.
func _band_in_voxels() -> float:
	var per: float = ctx.wereld.px_per_hoogte()
	return float(Hits.RIJ) / maxf(0.001, per)

# -------------------------------------------------------------- de opstelling

## De laagste rand die de rij mag halen: de onderkant van het frame, of de
## bovenkant van de rekenbalk als die er staat (§3.1, B2).  Wat onder de
## balk ligt is al aan de balk gegeven; een rij die tot `kader.size.y` door
## zakkt landt op het papier van de kaart en wordt door `Hits` weer omhoog
## geworpen, en dan weet het spel niet meer waar het aan toe is.
func _bodem(kader: Rect2) -> float:
	var balk: float = ctx.wereld.balk_hoog()
	if balk <= 0.0 or not Ui.balk_aan():
		return kader.end.y
	return maxf(RAND + KNOP, kader.end.y - balk)

## De vier opstellingen van games-a.md §4.4, gekozen uit de KADERMAAT en de
## gemeten Controlmaten in plaats van uit een DOM-meting ná een tekenbeurt:
##
##   `gewoon`  de rij vlak boven het sleutelbord, de kaart erboven;
##   `stapel`  de kaart tegen de bovenrand en de rij precies zoveel lager als de
##             kaart nodig heeft (portret en de smalle telefoon);
##   `naast`   liggende telefoon: de kaart uiterst links, de rij rechts ernaast
##             op haar eigen hoogte;
##   `krap`    er past niets naast en niets boven elkaar: de rij gaat vóór en
##             zakt zo laag als het kader toelaat, de kaart neemt wat overblijft;
##   `wand`    EERSTE KEUS (eigenaar, 2026-09-23: "ja" op "zal ik het
##             sleutelspel ombouwen zodat de haakjes langs de muur hangen?"):
##             de plaatjes hangen óp de muur van het sleutelbord, op één
##             hoogte, van boven het bord verder naar achteren — boven de
##             koffer en het bankje, vóór de deur of erboven.  Een horizontale
##             lijn op de muur loopt op het scherm schuin omhoog naar achteren,
##             dus van links naar rechts lees je de getallen op volgorde.  Alleen
##             waar vier of vijf tikdoelen langs één muur passen (tablet,
##             computer, en sinds 2026-12-22 de STAANDE telefoon, waar de camera
##             dicht bij deze muur staat: `definitie().dichtbij`); op een
##             liggende telefoon niet, en dan de opstellingen hieronder;
##   `rechts`  de rij vlak boven het sleutelbord — dichter op elkaar als het
##             moet — en de kaart rechts naast de rij aan de wand.  Gekozen als
##             de andere opstellingen de rij van het bord af duwen (eigenaar,
##             2026-09-23: "helemaal niet relevant aan waar de tekst geplaatst
##             is"): aan de linkerwand van de receptie nam de kaart boven het
##             bord de muur in die de rij nodig had, en de rij zakte op het kleed
##             midden in de kamer.
##
## De drempels zijn geen ronde getallen maar de vraag zelf: past de kaart nog
## bóven de rij (`kort`), en past ze ernáást (`smal`)?  Alles rekent in
## kader-units, precies zoals de knoppenlaag:
##   scherm-x = px0 + (x − z)·2k     scherm-y = py0 + (x + z − 2y)·k
## `_hoogte_voor()` is de omgekeerde weg (het `hoogteVoor` van de HTML).
##
## Staat de vraagkaart in de rekenbalk (`in_balk`), dan is de vraag "past de
## kaart boven of naast de rij" niet meer aan de orde: de kaart ligt
## onderaan het frame bij de vinger van het kind.  De rij houdt dan haar
## eigen plek en `werk`/`bodem` houden haar boven het papier van de balk.
func _opbouw(b: Dictionary) -> Dictionary:
	var kader: Rect2 = ctx.wereld.speel_rect()
	var k: float = float(ctx.wereld.schaal().get("k", 1.0))
	var n := _haken(b).size()
	var basis := _hoog(0.2) if _drie_cijfers(b) else _hoog(0.1625)
	var dx_min := maxf(1.0, ceilf(STAP_MIN / maxf(0.001, 4.0 * k)))
	var dx := maxf(basis, dx_min)
	var wolk_y := _hoog(0.4625)
	var kaart_maat := _kaart_maat()

	# de rij hangt vlak boven het sleutelbord zelf: dat is haar plek in de
	# wereld, en de plaat van het bord komt uit `Rooms`, nooit uit een getal hier
	var bord_vlak := _bord_vlak()
	var rij_py_nat := _py_van(_hoog(0.6))
	if bord_vlak.size.y > 0.0:
		rij_py_nat = bord_vlak.position.y - GAT - KNOP * 0.5
	var bodem := _bodem(kader)
	var in_balk: bool = Ui.balk_aan() and Ui.balk_kaart() == KAART
	# `werk` is het kader zoals de PLAATSING het mag gebruiken: dezelfde
	# breedte, maar de onderkant ligt op de bovenrand van de balk.  De
	# moduskeuze hieronder gebruikt het echte kader — `kort` gaat over de
	# schil, niet over de balk — maar elk rect dat hieronder ontstaat moet
	# boven de balk blijven, anders zet `Hits` het alsnog weg en weet het
	# spel niet meer waar het aan toe is.
	var werk := Rect2(kader.position, Vector2(kader.size.x,
		maxf(1.0, bodem - kader.position.y)))
	var wand := _opbouw_wand(n, k, kaart_maat, bord_vlak, werk, wolk_y, not in_balk)
	if not wand.is_empty():
		return wand
	rij_py_nat = clampf(rij_py_nat, RAND + KNOP * 0.5,
		maxf(RAND + KNOP * 0.5, bodem - RAND - KNOP * 0.5))
	# de kaart hoort bij de rij en staat er normaal gesproken boven
	var kaart_py_nat := rij_py_nat - KNOP * 0.5 - GAT - kaart_maat.y * 0.5
	# `kort` is het lage-kaderbreekpunt van architecture.md §4.5 (`height < 450`,
	# het punt waarop de schil zelf al inklapt): daar staat de kaart bóven de rij
	# het halve wereldbeeld in de weg.  `smal` is de vraag zelf: passen de kaart
	# en de rij naast elkaar, met de kleinst toegestane stap tussen twee plaatjes?
	var rij_min := float(n - 1) * 4.0 * dx_min * k + KNOP
	var kort := kader.size.y < LAAG_KADER
	var smal := kader.size.x < kaart_maat.x + GAT + rij_min + 2.0 * RAND
	var modus := "krap" if (kort and smal) else ("naast" if kort else "stapel")

	# 1. de kaart kiest eerst — zij is `vast` en de rij moet weten waar zij komt
	var kaart_py := kaart_py_nat
	var links_min := RAND
	var naast_px := -1.0          # `naast`: where the card's middle goes
	match modus:
		"stapel":
			kaart_py = maxf(kaart_py_nat, RAND + kaart_maat.y * 0.5)
		"naast":
			# de kaart uiterst links, de rij rechts ernaast.  (2026-12-29: tegen
			# de ONDERrand, het was op halve hoogte — de strook hangt naast de
			# kaart en moet onder de gast blijven, die nu aan de balie wacht.)
			kaart_py = maxf(RAND + kaart_maat.y * 0.5, werk.size.y - RAND - kaart_maat.y * 0.5)
			# (2026-12-29: really against the left edge.  The board hung at the
			# far end of the left wall and the card under it was there by itself;
			# since the board hangs in the room's core the card is sent there.)
			# The column is as wide as the wider of card and strip, the card in
			# its middle: the strip keeps the top of that column, over the board.
			var kaart_px := 2.0 + maxf(kaart_maat.x, _strook_breed()) * 0.5
			naast_px = kaart_px
			# de kolom van de kaart is zo breed als de breedste van kaart en
			# getallenstrook: staat de gast aan de balie (en dat doet hij sinds
			# het bord op hem wacht, eigenaar 2026-09-23), dan neemt hij de vloer
			# naast de kaart in en stapelt de strook bóven in die kolom — en daar
			# mag het eerste haakje niet onder liggen
			links_min = kaart_px + maxf(kaart_maat.x, _strook_breed()) * 0.5 + GAT
		"krap":
			kaart_py = RAND + kaart_maat.y * 0.5
	# K1: in een laag kader is er boven het sleutelbord geen plek voor zowel de
	# kaart als de strook met de vier getalknoppen — de strook zou daar tegen
	# het bord zelf aan drukken.  Zet de kaart dan ONDER het bord: zo blijft
	# haar eigen voorwerp vrij (dekking 0) en houdt de knoppenlaag de strook
	# rechts naast de kaart kwijt, op de vrije vloer onder de rij.
	if _stap() == STAP_REKEN and kort and bord_vlak.size.y > 0.0:
		kaart_py = maxf(kaart_py, bord_vlak.end.y + GAT + kaart_maat.y * 0.5)
	# ze mag over de wereld staan, maar niet over het bord waar ze aan hangt
	# (`Hits._wijk_omhoog` doet dat ook, maar dan weet de rij het niet)
	kaart_py = _wijk_kaart(kaart_py, kaart_maat, bord_vlak, werk)

	# 2. de breedte: kleinere stappen, dan pas een tweede regel
	dx = _pas_dx(dx, dx_min, n, werk, k, links_min)
	var per_regel := _per_regel(dx, n, werk, k, links_min)
	@warning_ignore("integer_division")
	var regels := (n + per_regel - 1) / per_regel
	var hoog := KNOP + float(regels - 1) * float(Hits.RIJ)
	# ... en dan schuift de rij langs de wand tot ze binnen haar ruimte valt
	var schuif := _pas_schuif(dx, 0.0, per_regel, werk, k, links_min)
	# (2026-12-29: the board hangs nearer the middle of the frame, so the row is
	# pushed back along the wall more often.)  Never so far that a plate lands on
	# the board itself: within `Hits.VLAK_NABIJ` it would take the board as its
	# own object and stick to it.
	schuif = _los_van_bord(dx, schuif, per_regel)

	# 3. de hoogte van de rij, ten opzichte van de kaart zoals die er nu staat
	var rij_py := rij_py_nat
	# Staat de kaart in de rekenbalk, dan is `kaart_r` hier fiction: de kaart
	# ligt onderaan het frame bij de vinger van het kind, niet boven de rij.
	# De rij hoeft dan niet meer voor haar op te offeren en houdt haar eigen
	# plek boven het bord.
	var kaart_r := _kaart_rect(kaart_py, kaart_maat, werk)
	if in_balk:
		kaart_r = Rect2()
	match modus:
		"stapel":
			rij_py = maxf(rij_py_nat, kaart_r.end.y + GAT + KNOP * 0.5)
		"krap":
			# de rij gaat vóór en zakt zo laag als het kader toelaat; ligt de
			# kaart daar al, dan gaat de rij er juist bovenop staan
			rij_py = bodem - RAND - hoog + KNOP * 0.5
			if rij_py - KNOP * 0.5 < kaart_r.end.y + GAT:
				rij_py = kaart_r.position.y - GAT - hoog + KNOP * 0.5
	rij_py = clampf(rij_py, RAND + KNOP * 0.5,
		maxf(RAND + KNOP * 0.5, bodem - RAND - hoog + KNOP * 0.5))
	# en ze mag op geen enkel meubelstuk en niet op de kaart staan
	rij_py = _wijk_van_voorwerpen(rij_py, dx, schuif, werk, kaart_py, kaart_maat,
		per_regel, regels)

	if modus == "stapel" and is_equal_approx(rij_py, rij_py_nat) \
			and (in_balk or is_equal_approx(kaart_py, kaart_py_nat)) \
			and is_equal_approx(dx, basis) and is_zero_approx(schuif) and regels == 1:
		modus = "gewoon"
	# Is de rij van het bord af geduwd — onder het bord, of meer dan twee
	# banden van haar plek erboven?  Dan hangt ze liever vlak boven het bord
	# met de kaart ernaast (`rechts`), of, staat de kaart in de balk, gewoon
	# vlak boven het bord met kleinere stappen.
	if bord_vlak.size.y > 0.0 and not kort and modus != "gewoon":
		var boven_bord := bord_vlak.position.y - GAT - KNOP * 0.5
		if rij_py - KNOP * 0.5 > bord_vlak.end.y or absf(rij_py - boven_bord) > 2.0 * float(Hits.RIJ):
			var r := _opbouw_rechts(n, basis, dx_min, k, kaart_maat, bord_vlak, werk,
				wolk_y, not in_balk)
			if not r.is_empty():
				return r
	var uit := {"modus": modus, "haak_y": _hoogte_voor(rij_py), "dx": dx, "schuif": schuif,
		"wolk_y": wolk_y, "kaart_y": _hoogte_voor(kaart_py), "kaart_py": kaart_py,
		"kaart_maat": kaart_maat, "rij_py": rij_py, "n": n,
		"per_regel": per_regel, "regels": regels}
	if modus == "naast" and naast_px > 0.0 and not in_balk:
		uit["kaart_px"] = naast_px
	return uit


## De opstelling `wand` (zie `_opbouw`).  Eén voxel langs de muur is 2k px
## opzij op het scherm en één voxel hoogte 2k px omhoog, dus een plaatje van 48
## px is `48 / 2k` voxels groot en twee plaatjes staan `53 / 2k` voxels uit
## elkaar.  Gezocht wordt de laagste hoogte boven het bord waarop de hele rij
## vrij hangt — van geen meubel, geen ander ding, geen deur en niets vasts van
## een ander iets afdekt en binnen het kader blijft — met het eerste plaatje
## boven de voorkant van het bord, of iets verder naar achteren.  Daarna krijgt
## de kaart een vrije plek bij de rij.  {} als dat niet lukt.
func _opbouw_wand(n: int, k: float, kaart_maat: Vector2, bord_vlak: Rect2, werk: Rect2,
		wolk_y: float, met_kaart: bool) -> Dictionary:
	var r := Rooms.get_kamer(ctx.kamer)
	if n <= 0 or bord_vlak.size.y <= 0.0 or k <= 0.001 or r == null:
		return {}
	var bx := float(_bord_plek.get("x", 0.0))
	var bz := float(_bord_plek.get("z", 0.0))
	var langs_z := bx <= bz          # het bord hangt aan de linkerwand x = 0
	var bord_mid := bz if langs_z else bx
	var lengte := float(r.d if langs_z else r.w)
	# van links naar rechts op het scherm: naar achteren langs de linkerwand
	# (z omlaag), van de hoek af langs de achterwand (x omhoog)
	var richting := -1.0 if langs_z else 1.0
	var half := (KNOP * 0.5) / (2.0 * k)
	var stap := ceilf(STAP_MIN / (2.0 * k))
	var bord_half := 10.5            # het sleutelbord is 21 voxels breed
	# wat een plaatje niet mag raken: alles in de kamer, maar het bord en de
	# deuren van DEZE muur met hun echte schuine vorm — hun schermrechthoek is
	# voor de helft lege muur, en precies daar hangt de rij
	var hindernissen := _wand_hindernissen(r, langs_z)
	var begins: Array[float] = []
	for b0 in [bord_mid - richting * (bord_half - half), bord_mid,
			bord_mid + richting * (bord_half - half), bord_mid + richting * (bord_half + half + 1.0)]:
		begins.append(float(b0))
	if Ui.staand():
		# five plates from over the front half of the board would just touch the
		# notice board round the corner: a little further to the front they fit
		begins.append(bord_mid - richting * (bord_half - half + 3.5))
	# 2026-12-29: the board hangs in the room's core (z 52; it hung at z 84) and
	# the wall behind it is too short for a whole row.  So the row may also start
	# in FRONT of the board, with the board under its second, third ... plate.
	# Last, so every row that fits behind the board keeps its place.
	for j in range(1, n):
		begins.append(bord_mid - richting * stap * float(j))
	# ... and, on a frame that shows only the core's part of this wall, as far to
	# the front (the left wall) or to the right (the back wall) as the glass
	# shows: one voxel along the wall is 2k units on the screen
	var nul: Vector2 = ctx.wereld.mik_punt(0.0 if langs_z else WAND_AF, WAND_AF if langs_z else 0.0, 0.0)
	var rand_px := KNOP * 0.5 + RAND + 1.0
	if langs_z:
		var z_max := minf((nul.x - werk.position.x - rand_px) / (2.0 * k), lengte - 2.0 - half)
		begins.append(floorf(z_max * 2.0) / 2.0)
	else:
		var x_max := minf((werk.end.x - rand_px - nul.x) / (2.0 * k), lengte - 2.0 - half)
		begins.append(floorf(x_max * 2.0) / 2.0 - stap * float(n - 1))
	var h := 6.0
	# het midden van elk plaatje op de muur: op een kleine wereld (staand, met
	# de rekenbalk) past de rij alleen hoog boven de deur langs
	while h < float(r.wand) - 2.0:
		for b0 in begins:
			var rij := _wand_rij(n, b0, richting * stap, h, langs_z)
			if rij.is_empty():
				continue
			var eerste: float = b0
			var laatste: float = b0 + richting * stap * float(n - 1)
			if minf(eerste, laatste) - half < 2.0 or maxf(eerste, laatste) + half > lengte - 2.0:
				continue
			var vrij := true
			for pr in rij:
				var rr: Rect2 = pr
				if rr.position.x < werk.position.x + RAND or rr.end.x > werk.end.x - RAND \
						or rr.position.y < werk.position.y + RAND or rr.end.y > werk.end.y - RAND \
						or _raakt_vorm(rr.grow(GAT * 0.5), hindernissen):
					vrij = false
					break
			if not vrij:
				continue
			var lay := {"modus": "wand", "langs_z": langs_z, "haak_0": b0,
				"haak_stap": richting * stap, "haak_h": h, "haak_y": h, "dx": 0.0,
				"schuif": 0.0, "wolk_y": wolk_y, "n": n, "per_regel": n, "regels": 1,
				"rij_py": (rij[0] as Rect2).get_center().y, "kaart_maat": kaart_maat}
			if not met_kaart:
				lay["kaart_y"] = _hoogte_voor((rij[0] as Rect2).get_center().y)
				lay["kaart_py"] = (rij[0] as Rect2).get_center().y
				return lay
			var kaart := _wand_kaart(rij, kaart_maat, bord_vlak, werk)
			if kaart.size.x <= 0.0:
				continue
			lay["kaart_px"] = kaart.get_center().x
			lay["kaart_py"] = kaart.get_center().y
			lay["kaart_y"] = _hoogte_voor(kaart.get_center().y)
			return lay
		h += 1.5
	return {}

## Wat een `wand`-plaatje niet mag raken, als schermvormen: elk ding in de kamer
## (vast decor, slots, los decor, dingen — de gasten niet, die lopen en staan
## op de vloer) met zijn schermrechthoek, maar wat OP deze muur hangt of erin
## zit — het sleutelbord zelf, de deuren — met zijn echte schuine vorm, en de
## vaste kaarten van anderen.
func _wand_hindernissen(r: Rooms.Kamer, langs_z: bool) -> Array[PackedVector2Array]:
	var uit: Array[PackedVector2Array] = []
	var stukken: Array = []
	stukken.append_array(r.decor)
	stukken.append_array(r.slots.values())
	stukken.append_array(ctx.wereld.decor_lijst(ctx.kamer))
	stukken.append_array(ctx.wereld.dingen(ctx.kamer))
	for stuk in stukken:
		if typeof(stuk) != TYPE_DICTIONARY:
			continue
		var sd: Dictionary = stuk
		var model := str(sd.get("model", sd.get("n", "")))
		if model.is_empty() or not Art.heeft_model(model):
			continue
		if model == "sleutelbordz" or model == "sleutelbord":
			continue                    # zijn echte vorm staat hieronder
		var v: Rect2 = ctx.wereld.vlak_van(model, float(sd.get("x", 0.0)), float(sd.get("z", 0.0)),
			float(sd.get("hoog", sd.get("y", 0.0))), sd.get("params", {}))
		if v.size.x > 0.0:
			uit.append(_rect_vorm(v))
	# het bord: 21 breed langs de muur, van 6 tot 18 hoog (`ArtDecor.sleutelbord`)
	var bx := float(_bord_plek.get("x", 0.0))
	var bz := float(_bord_plek.get("z", 0.0))
	uit.append(_muurvorm(langs_z, (bz if langs_z else bx) - 10.5,
		(bz if langs_z else bx) + 10.5, BORD_ONDER, BORD_BOVEN + GAT_WAND))
	for dr in r.deuren:
		var dl := str(dr.get("wand", "z")) == "z"     # een deur in de muur z = 0 loopt langs x
		if dl == langs_z:
			continue                    # een deur in de andere muur
		var a := float(dr.get("at", 0))
		var bb := a + float(dr.get("breed", 12))
		uit.append(_muurvorm(langs_z, a - GAT_WAND, bb + GAT_WAND, 0.0,
			float(Rooms.deur_hoog(r, dr)) + LATEI + GAT_WAND))
	for v in _vaste_vlakken():
		uit.append(_rect_vorm(v))
	return uit

## Een stuk muur als schermvorm: van `van` tot `tot` langs de muur, van `laag`
## tot `hoog` omhoog.
func _muurvorm(langs_z: bool, van: float, tot: float, laag: float, hoog: float) -> PackedVector2Array:
	var hoeken := PackedVector2Array()
	for p in [[van, laag], [tot, laag], [tot, hoog], [van, hoog]]:
		var pos: float = p[0]
		var y: float = p[1]
		hoeken.append(ctx.wereld.mik_punt(0.0 if langs_z else pos, pos if langs_z else 0.0, y))
	return hoeken

static func _rect_vorm(v: Rect2) -> PackedVector2Array:
	return PackedVector2Array([v.position, Vector2(v.end.x, v.position.y), v.end,
		Vector2(v.position.x, v.end.y)])

static func _raakt_vorm(r: Rect2, vormen: Array[PackedVector2Array]) -> bool:
	var rv := _rect_vorm(r)
	for v in vormen:
		if not Geometry2D.intersect_polygons(rv, v).is_empty():
			return true
	return false

## De schermrechthoeken van de plaatjes van een `wand`-rij.
func _wand_rij(n: int, begin: float, stap: float, h: float, langs_z: bool) -> Array[Rect2]:
	var uit: Array[Rect2] = []
	for i in n:
		var pos := begin + stap * float(i)
		var p := {"x": WAND_AF, "z": pos, "y": h} if langs_z else {"x": pos, "z": WAND_AF, "y": h}
		var m: Vector2 = ctx.wereld.mik_punt(float(p["x"]), float(p["z"]), float(p["y"]))
		uit.append(Rect2(m - Vector2(KNOP, KNOP) * 0.5, Vector2(KNOP, KNOP)))
	return uit

## Een vrije plek voor de kaart bij een `wand`-rij: boven het begin van de rij,
## rechts van het eind, onder het begin (op de vloer vóór bord en bankje), of
## rechts onder het eind — de eerste die geen plaatje, niet het bord, niet de
## balie en niets vasts raakt en binnen het kader blijft.
func _wand_kaart(rij: Array[Rect2], maat: Vector2, bord_vlak: Rect2, werk: Rect2) -> Rect2:
	var mijden: Array[Rect2] = [bord_vlak.grow(GAT)]
	for pr in rij:
		mijden.append(pr.grow(GAT))
	mijden.append_array(World.vlakken_van_balie(ctx.kamer))
	mijden.append_array(_vaste_vlakken())
	var eerste: Rect2 = rij[0]
	var laatste: Rect2 = rij[rij.size() - 1]
	var links := minf(eerste.position.x, bord_vlak.position.x)
	var plekken: Array[Rect2] = [
		Rect2(Vector2(links, eerste.position.y - GAT - maat.y), maat),
		Rect2(Vector2(laatste.end.x + GAT, laatste.get_center().y - maat.y * 0.5), maat),
		Rect2(Vector2(links, maxf(eerste.end.y, bord_vlak.end.y) + GAT), maat),
		Rect2(Vector2(laatste.end.x + GAT, laatste.end.y + GAT), maat),
	]
	for p in plekken:
		var q := p
		q.position.x = clampf(q.position.x, werk.position.x + RAND,
			maxf(werk.position.x + RAND, werk.end.x - RAND - maat.x))
		if q.position.y < werk.position.y + RAND or q.end.y > werk.end.y - RAND:
			continue
		if _raakt(q, mijden):
			continue
		return q
	return Rect2()


## Waar plaatje `i` hangt in de opstelling die er nu staat.
func _haak_punt(i: int, lay: Dictionary) -> Dictionary:
	if str(lay.get("modus", "")) == "wand":
		var pos := float(lay["haak_0"]) + float(lay["haak_stap"]) * float(i)
		if bool(lay.get("langs_z", true)):
			return {"x": WAND_AF, "z": pos, "y": float(lay["haak_h"])}
		return {"x": pos, "z": WAND_AF, "y": float(lay["haak_h"])}
	return _haak_plek(i, float(lay.get("dx", 0.0)), float(lay.get("haak_y", 0.0)),
		float(lay.get("schuif", 0.0)), int(lay.get("per_regel", 0)))


## De opstelling `rechts` (zie `_opbouw`): de rij vlak boven het sleutelbord,
## of één of twee banden hoger — nooit lager, want lager is de vloer — met de
## gewone stap en anders met de kleinste; de kaart rechts naast de rij, op
## dezelfde hoogte, binnen het kader.  `met_kaart` is false als de kaart in de
## rekenbalk staat: dan hoeft er naast de rij niets te passen.  {} als het niet
## past.
func _opbouw_rechts(n: int, basis: float, dx_min: float, k: float, kaart_maat: Vector2,
		bord_vlak: Rect2, werk: Rect2, wolk_y: float, met_kaart: bool) -> Dictionary:
	if n <= 0:
		return {}
	var vakken := _vlakken()
	vakken.append_array(_vaste_vlakken())
	var boven_bord := bord_vlak.position.y - GAT - KNOP * 0.5
	for dx in [maxf(basis, dx_min), dx_min]:
		var schuif := _pas_schuif(dx, 0.0, n, werk, k, RAND)
		for stap in 3:
			var py := boven_bord - float(stap) * float(Hits.RIJ)
			if py - KNOP * 0.5 < RAND:
				break
			var rij := _rij_vlak(py, dx, schuif, n, 1)
			if rij.end.x > werk.end.x - RAND or _raakt(rij, vakken):
				continue
			if not met_kaart:
				return {"modus": "gewoon", "haak_y": _hoogte_voor(py), "dx": dx,
					"schuif": schuif, "wolk_y": wolk_y, "kaart_y": _hoogte_voor(py),
					"kaart_py": py, "kaart_maat": kaart_maat, "rij_py": py, "n": n,
					"per_regel": n, "regels": 1}
			# de kaart mijdt de rij, het bord en de balie (die mag een kaart
			# nooit afdekken, `Hits._kaart_vrij`): eerst rechts naast de rij op
			# haar hoogte, anders vlak onder de rij rechts van het bord
			var mijden: Array[Rect2] = [rij.grow(GAT), bord_vlak.grow(GAT)]
			mijden.append_array(World.vlakken_van_balie(ctx.kamer))
			var plekken: Array[Vector2] = [
				Vector2(rij.end.x + GAT + kaart_maat.x * 0.5, py),
				Vector2(maxf(bord_vlak.end.x + GAT + kaart_maat.x * 0.5, rij.get_center().x),
					rij.end.y + GAT + kaart_maat.y * 0.5),
			]
			for kp in plekken:
				var kx := kp.x
				var ky := clampf(kp.y, werk.position.y + RAND + kaart_maat.y * 0.5,
					werk.end.y - RAND - kaart_maat.y * 0.5)
				if kx + kaart_maat.x * 0.5 > werk.end.x - RAND:
					continue
				var kaart_r := Rect2(Vector2(kx - kaart_maat.x * 0.5,
					ky - kaart_maat.y * 0.5), kaart_maat)
				if _raakt(kaart_r, mijden):
					continue
				return {"modus": "rechts", "haak_y": _hoogte_voor(py), "dx": dx,
					"schuif": schuif, "wolk_y": wolk_y, "kaart_y": _hoogte_voor(ky),
					"kaart_py": ky, "kaart_px": kx, "kaart_maat": kaart_maat,
					"rij_py": py, "n": n, "per_regel": n, "regels": 1}
	return {}


## Hoeveel plaatjes er op één regel passen.  Onder de vijf tikdoelen breed
## (een kader van ~250 units) gaat de rij op twee regels verder.
func _per_regel(dx: float, n: int, kader: Rect2, k: float, links_min: float) -> int:
	var stap := 4.0 * dx * k
	if stap <= 0.0:
		return n
	var ruimte := kader.size.x - links_min - RAND - KNOP
	return clampi(int(floorf(ruimte / stap)) + 1, 1, n)


## De plaat van het sleutelbord op het scherm, uit `Rooms` + `World`.
func _bord_vlak() -> Rect2:
	var stuk: Dictionary = ctx.wereld.mik("sleutelbordz", ctx.kamer)
	if stuk.is_empty():
		return Rect2()
	var model := str(stuk.get("model", stuk.get("n", "")))
	if model.is_empty() or not Art.heeft_model(model):
		return Rect2()
	return ctx.wereld.vlak_van(model, float(stuk.get("x", 0.0)), float(stuk.get("z", 0.0)),
		float(stuk.get("hoog", stuk.get("y", 0.0))), stuk.get("params", {}))


## Waar de sommenkaart terechtkomt: op haar mikpunt, in het kader geklemd —
## precies wat `Hits._plaats_midden` doet, zodat de rij weet waar ze wél mag.
func _kaart_rect(py: float, maat: Vector2, kader: Rect2) -> Rect2:
	var mx := _px_van({"x": float(_bord_plek.get("x", 0.0)),
		"z": float(_bord_plek.get("z", 0.0)), "y": 0.0})
	var r := Rect2(Vector2(mx - maat.x * 0.5, py - maat.y * 0.5), maat)
	r.position.x = clampf(r.position.x, 2.0, maxf(2.0, kader.size.x - maat.x - 2.0))
	r.position.y = clampf(r.position.y, 2.0, maxf(2.0, kader.size.y - maat.y - 2.0))
	return r


## De kaart mag over de wereld staan, maar niet over het bord waar ze aan hangt
## (HOTEL.md §9).  `Hits` doet dit ook; hier is het nodig omdat de rij moet
## weten waar de kaart écht komt te staan.
func _wijk_kaart(py: float, maat: Vector2, vlak: Rect2, kader: Rect2) -> float:
	if vlak.size.y <= 0.0:
		return py
	for stap in 6:
		for teken in ([0] if stap == 0 else [-1, 1]):
			var p := py + float(teken * stap) * float(Hits.RIJ)
			if p - maat.y * 0.5 < RAND or p + maat.y * 0.5 > kader.size.y - RAND:
				continue
			var snij := _kaart_rect(p, maat, kader).intersection(vlak)
			if snij.size.x <= 0.001 or snij.size.y <= 0.001:
				return p
	return py


## De schermhoogte van een punt op de diepte van de rij.
func _py_van(y: float) -> float:
	var p: Vector2 = ctx.wereld.mik_punt(float(_bord_plek.get("x", 0.0)),
		float(_bord_plek.get("z", 0.0)), y)
	return p.y


func _px_van(plek: Dictionary) -> float:
	var p: Vector2 = ctx.wereld.mik_punt(float(plek["x"]), float(plek["z"]), float(plek["y"]))
	return p.x


## `hoogteVoor(som, py)` — de hoogte die een punt op deze diepte op scherm-y
## `py` zet.  Naar beneden afgerond: hooguit één stapje LAGER dan gevraagd.
func _hoogte_voor(py: float) -> float:
	var per: float = ctx.wereld.px_per_hoogte()
	if per <= 0.0:
		return 0.0
	return floorf((_py_van(0.0) - py) / per)


## Kleinere stappen als de rij anders breder wordt dan de ruimte die ze heeft
## (`links_min` is de linkerrand van die ruimte: de kaderrand, of de rechterkant
## van de kaart in de opstelling `naast`).
func _pas_dx(dx: float, dx_min: float, n: int, kader: Rect2, k: float,
		links_min: float) -> float:
	if n <= 1:
		return dx
	var ruimte := kader.size.x - links_min - RAND - KNOP
	var past := ruimte / maxf(0.001, float(n - 1) * 4.0 * k)
	return maxf(dx_min, minf(dx, floorf(past)))


## De hele rij schuift langs de wand tot ze binnen haar ruimte valt.  Eén stap
## `(x+1, z−1)` verplaatst haar `4k` px naar rechts en houdt de diepte gelijk,
## dus ze blijft waterpas en houdt haar plek in de tekenvolgorde (`schuifVoor`).
func _pas_schuif(dx: float, schuif: float, n: int, kader: Rect2, k: float,
		links_min: float) -> float:
	var stap := maxf(0.001, 4.0 * k)
	var rechts := _px_van(_haak_plek(maxi(0, n - 1), dx, 0.0, schuif)) + KNOP * 0.5
	if rechts > kader.size.x - RAND:
		schuif -= ceilf((rechts - (kader.size.x - RAND)) / stap)
	var links := _px_van(_haak_plek(0, dx, 0.0, schuif)) - KNOP * 0.5
	if links < links_min:
		schuif += ceilf((links_min - links) / stap)
	return schuif


## Schuif de rij verder terug tot geen plaatje meer op het bord zelf mikt.
func _los_van_bord(dx: float, schuif: float, per_regel: int) -> float:
	for _i in 4:
		var raak := false
		for kol in maxi(1, per_regel):
			if absf(schuif + dx * float(kol + 1)) <= Hits.VLAK_NABIJ:
				raak = true
		if not raak:
			break
		schuif -= 2.0
	return schuif


## De rij stapt in hele banden omhoog (en anders omlaag) tot ze geen meubelstuk
## en niet de sommenkaart meer raakt.  Dat is wat `hits.js` met vier
## ontwijkrondes deed en wat hier één keer, vóór de eerste tekenbeurt gebeurt.
func _wijk_van_voorwerpen(rij_py: float, dx: float, schuif: float, kader: Rect2,
		kaart_py: float, kaart_maat: Vector2, per_regel: int, regels: int) -> float:
	var vakken := _vlakken()
	vakken.append_array(_vaste_vlakken())
	vakken.append(_kaart_rect(kaart_py, kaart_maat, kader).grow(GAT))
	for stap in 8:
		for teken in ([0] if stap == 0 else [-1, 1]):
			var py: float = rij_py + float(teken * stap) * float(Hits.RIJ)
			var r := _rij_vlak(py, dx, schuif, per_regel, regels)
			if r.position.y < RAND or r.end.y > kader.size.y - RAND:
				continue
			if not _raakt(r, vakken):
				return py
	return rij_py


## De rechthoek die alle plaatjes samen op het scherm innemen; `py` is de
## middenlijn van de eerste regel, want elk plaatje staat met zijn midden op
## zijn mikpunt.
func _rij_vlak(py: float, dx: float, schuif: float, per_regel: int, regels: int) -> Rect2:
	var links := _px_van(_haak_plek(0, dx, 0.0, schuif, per_regel)) - KNOP * 0.5
	var rechts := _px_van(_haak_plek(maxi(0, per_regel - 1), dx, 0.0, schuif, per_regel)) \
		+ KNOP * 0.5
	return Rect2(Vector2(links, py - KNOP * 0.5),
		Vector2(maxf(KNOP, rechts - links), KNOP + float(regels - 1) * float(Hits.RIJ)))


func _raakt(r: Rect2, vakken: Array[Rect2]) -> bool:
	for v in vakken:
		var snij := r.intersection(v)
		if snij.size.x > 0.001 and snij.size.y > 0.001:
			return true
	return false


## Elke plaatrechthoek die op dit moment in de kamer staat: het vaste decor uit
## `Rooms`, het losse decor van de wereld en de gasten zelf.
func _vlakken(met_gasten := true) -> Array[Rect2]:
	var uit: Array[Rect2] = []
	var r := Rooms.get_kamer(ctx.kamer)
	var stukken: Array = []
	if r != null:
		stukken.append_array(r.decor)
		stukken.append_array(r.slots.values())
	stukken.append_array(ctx.wereld.decor_lijst(ctx.kamer))
	stukken.append_array(ctx.wereld.dingen(ctx.kamer))
	for stuk in stukken:
		if typeof(stuk) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = stuk
		var model := str(s.get("model", s.get("n", "")))
		if model.is_empty() or not Art.heeft_model(model):
			continue
		var vlak: Rect2 = ctx.wereld.vlak_van(model, float(s.get("x", 0.0)), float(s.get("z", 0.0)),
			float(s.get("hoog", s.get("y", 0.0))), s.get("params", {}))
		if vlak.size.x > 0.0:
			uit.append(vlak)
	if not met_gasten:
		return uit
	for d in ctx.wereld.dieren(ctx.kamer):
		var vlak: Rect2 = ctx.wereld.vlak_van_dier(d.id)
		if vlak.size.x > 0.0:
			uit.append(vlak)
	return uit


## Wat vóór de rij zijn plek al heeft gekozen: alles in de vaste laag met een
## hogere prioriteit dan de rij zelf (de kaart van het hotel, het cijferpad).
## Die staan er al als de rij aan de beurt is, dus de rij moet er zelf omheen —
## anders tilt `Hits._wijk_omhoog` één plaatje een band op en is de rij geen rij
## meer.  Wat lager staat (een naamplaatje, een cijfer) wijkt juist vóór de rij.
func _vaste_vlakken() -> Array[Rect2]:
	var uit: Array[Rect2] = []
	var dbg := Hits.debug()
	for id in dbg.keys():
		var spot := Hits.spot(id)
		if spot == null or spot.door == ctx.id:
			continue
		var d: Dictionary = dbg[id]
		if int(d.get("laag", 9)) != Hits.Laag.VAST or int(d.get("prio", 0)) <= 12:
			continue
		uit.append(d["rect"])
	return uit


## De maat die de sommenkaart nodig heeft.  Een Control kent zijn minimum
## synchroon zodra hij in de themaboom hangt, dus er hoeft niets gemeten te
## worden ná een tekenbeurt.
func _kaart_maat() -> Vector2:
	var s := Hits.spot("sl_kaart")
	if s != null and is_instance_valid(s.knoop) and s.knoop is UiSomkaart:
		# De kaart van K1 heeft áltijd een hulpregel.  Ruw meten doet die regel
		# dan op een verkeerde breedte antwoorden: één zin van vier woorden wordt
		# een strook van kaderhoogte (659 units).  `Ui.kaart_mat()` meet de
		# hulpregel op de breedte waarop de kaart écht getekend wordt — precies
		# wat `Hits._maat_van()` ook doet, dus nu plant het spel op de maat die
		# de knoppenlaag werkelijk gebruikt.
		var eerlijk: Vector2 = Ui.kaart_mat(s.knoop)
		if eerlijk.x > 0.0 and eerlijk.y > 0.0:
			return eerlijk
	return Vector2(UiSomkaart.BREED_KLEIN if Ui.smal() else UiSomkaart.BREED, 96.0)

## De breedte van de getallenstrook onder de vraagkaart, 0 zonder strook.
func _strook_breed() -> float:
	var s := Hits.spot(KAART + "_keuzes")
	if s == null or not is_instance_valid(s.knoop):
		return 0.0
	return (s.knoop as Control).get_combined_minimum_size().x

# ----------------------------------------------------------------- tekenen

## Alles wat dit spel op het scherm zet, in één beurt: eerst de kaart (die weet
## haar maat meteen), dan de opstelling, dan de rij, de sleutel, het wolkje
## en de deurplaatjes in de gang.
func _teken() -> void:
	if not actief or _p.is_empty():
		return
	ctx.hotspots.wis_alles()
	# niets van het bord zolang de gast van deze sleutel naar de balie loopt
	# (`_haal_gast`); de lampjes boven de deuren in de gang blijven branden
	if not _wacht.is_empty():
		_deur_plaatjes()
		ctx.wereld.vuil()
		return
	var b := _bord_nu()
	if b.is_empty():
		return
	var s := _sleutel_nu()
	_teken_kaart(b, s)
	_lay = _opbouw(b)
	_verzet_kaart(_lay)
	_teken_haken(b, _lay)
	_teken_sleutel(s)
	_teken_wolk(s, _lay)
	_deur_plaatjes()
	ctx.wereld.vuil()
	_meld_rij()


## Eén machineleesbare regel per tekenbeurt, voor de browserproef: welke sleutel
## in de hand zit en waar elk plaatje ligt.  De knoppenlaag plaatst pas in de
## volgende tekenbeurt, dus de regel wacht één beurt (`res://games/_voorbeeld/`
## doet hetzelfde).
func _meld_rij() -> void:
	if not await na(0.05):
		return
	var s := _sleutel_nu()
	var rijtje: Array[String] = []
	for i in _haken(_bord_nu()).size():
		var spot := Hits.spot("sl_h%d" % i)
		if spot != null and is_instance_valid(spot.knoop):
			rijtje.append("sl_h%d=%s" % [i, str((spot.knoop as Control).get_global_rect())])
			# on a line of its own too: that is how `tools/speel.js` finds a button
			print("[probe] ", rijtje.back())
	var staat := func(id: String) -> String:
		return "1" if Hits.spot(id) != null else "0"
	print("[probe] sleutels opbouw=", _lay.get("modus", ""), " nu=", int(_p.get("nu", 0)),
		" stap=", _stap(), " gekozen=", _gekozen(), " gat=", _gat_nu(),
		" sleutel=", int(s.get("nummer", -1)), " goed=", int(s.get("haak", -1)),
		" missers=", int(_p.get("missers", 0)), " klaar=", bool(_p.get("klaar", false)),
		" sl_key=", staat.call("sl_key"), " sl_tag=", staat.call("sl_tag"),
		" rij=[", " ".join(rijtje), "]")


## De rij staat er nooit kaal (HOTEL.md §9): één gewone vraag erboven, met het
## pictogram vooraan op diezelfde regel.  K1 maakt er twee kaarten van: de
## reken-kaart met vier getalknoppen en de hang-kaart met het gekozen getal.
func _teken_kaart(b: Dictionary, s: Dictionary) -> void:
	var kamers := str(_p.get("variant", "")) == "kamers"
	if s.is_empty():
		_kaart = ctx.ui.somkaart("sleutelbordz", _rij_tekst(b), {
			"id": KAART, "kamer": ctx.kamer, "hoog": _hoog(0.775), "pad": false,
			"icoon": "🔑", "regel": "De rij is nu af", "titel": "De rij is nu af",
			"balk": _in_balk(),
			# the board plans card, hooks and strip as one layout of its own
			# (`_opbouw`); the pair rule of `Hits` would move the card out of the
			# place the hook row was planned around (world.md §5.5)
			"paar": false,
		})
		if _kaart != null:
			_kaart.klaar()
		return
	var nummer := int(s.get("nummer", 0))
	var gast := str(s.get("gast", ""))
	if _stap() == STAP_REKEN:
		var vraag := VRAAG_MIST_KAMER if kamers else VRAAG_MIST
		# Op een laag kader is elk duimpje hoogteschaar: de rij staat al op het
		# bord zelf, dus de somregel van de kaart is daar een dubbeling van.
		# Zonder die regel is de kaart laag genoeg om onder het bord te passen
		# (zie `_opbouw`) en houdt ze haar eigen voorwerp vrij.
		var som := "" if ctx.wereld.kader_rect().size.y < LAAG_KADER else _rij_tekst(b)
		_kaart = ctx.ui.somkaart("sleutelbordz", som, {
			"id": KAART, "kamer": ctx.kamer, "hoog": _hoog(0.775), "pad": false,
			"icoon": "🔑", "regel": vraag, "titel": vraag,
			"balk": _in_balk(),
			# the board plans card, hooks and strip as one layout of its own
			# (`_opbouw`); the pair rule of `Hits` would move the card out of the
			# place the hook row was planned around (world.md §5.5)
			"paar": false,
			"regel2": VRAAG_WACHT % str(s.get("naam", "")),
			"goed": nummer, "min": 1, "max": _cijfers(), "max_getal": _plafond(),
			"liever": _buren_zichtbaar(_gat_nu()), "dier": gast,
			# the strip's seed is the board's own day, not today's
			# (`Ui._getal_keuzes` takes today): an open key keeps its four
			# numbers across a new day (wave 2, R2)
			"zaad": (hash(KAART) % 100003) + int(_p.get("dag", ctx.state.s["dag"])) * 17,
			"on_ok": _op_getal,
		})
	else:
		var titel := TITEL_HANG % nummer
		_kaart = ctx.ui.somkaart("sleutelbordz", _rij_tekst(b), {
			"id": KAART, "kamer": ctx.kamer, "hoog": _hoog(0.775), "pad": false,
			"icoon": "🔑", "regel": titel, "titel": titel, "vak": true, "dier": gast,
			"balk": _in_balk(),
			# the board plans card, hooks and strip as one layout of its own
			# (`_opbouw`); the pair rule of `Hits` would move the card out of the
			# place the hook row was planned around (world.md §5.5)
			"paar": false,
		})
		if _kaart != null:
			_kaart.zet(str(_gekozen() if _gekozen() > 0 else nummer))
	if _kaart != null:
		var hulp := _hulp_tekst()
		if not hulp.is_empty():
			_kaart.hulp(hulp)


## De keuze is gedaan (K1).  Goed: het getal gaat op de sleutel en de beurt
## schuift door naar de hang-stap.  Fout: een misser die niets kost en niets
## verklapt — de kaart komt met dezelfde vier keuzes terug, want het zaad van de
## kaart is niet verzet, en de gast wordt alleen `sip`, nooit weggestuurd.
func _op_getal(n: int, _kaart) -> void:
	if not actief:
		return
	var s := _sleutel_nu()
	if s.is_empty():
		return
	if n != int(s.get("nummer", 0)):
		_mis(int(s.get("haak", _gat_nu())))
		return
	_p["gekozen"] = n
	_p[STAP_KEY] = STAP_HANG
	ctx.snd.munt()
	ctx.snd.ja()
	_teken()
	var bron := Ui.bron_van("sl_key")
	if bron != null:
		bron.zet(n, 1)
	State.bewaar()
	_kort_wolkje("sl_kies", TITEL_KRIJGT % [str(s.get("naam", "")), n], "goed")


## De kaart gaat naar de hoogte die de opstelling voor haar koos.  Het mikpunt
## van een hotspot mag verzet worden; de knoppenlaag leest het elke beurt
## opnieuw, dus er hoeft geen Control opnieuw gebouwd te worden — en zo staat de
## kaart al goed vóór haar eerste tekenbeurt.
func _verzet_kaart(lay: Dictionary) -> void:
	var spot := Hits.spot("sl_kaart")
	if spot == null:
		return
	spot.y = float(lay.get("kaart_y", spot.y))
	# `rechts`: de kaart schuift over de diepte van het bord naar rechts, tot
	# naast de rij — één stap (x+1, z−1) is 4k px, en de diepte blijft gelijk
	if lay.has("kaart_px"):
		var k: float = float(ctx.wereld.schaal().get("k", 1.0))
		var bx := float(_bord_plek.get("x", 0.0))
		var bz := float(_bord_plek.get("z", 0.0))
		var nu := _px_van({"x": bx, "z": bz, "y": 0.0})
		var sch := (float(lay["kaart_px"]) - nu) / maxf(0.001, 4.0 * k)
		spot.x = bx + sch
		spot.z = bz - sch


## De nummerplaatjes aan de wand: sleepdoelen met hun getal erop.  K1: het
## actieve gat is het meest linkse lege haakje en dat gloeit tijdens `reken`;
## een later gat blijft een `?`.  In de hang-stap gloeien alle lege haakjes.
func _teken_haken(b: Dictionary, lay: Dictionary) -> void:
	var haken := _haken(b)
	var drie := _drie_cijfers(b)
	var gat := _gat_nu()
	var hang := _stap() == STAP_HANG
	for i in haken.size():
		var h: Dictionary = haken[i]
		var leeg := _is_leeg(h)
		var w := int(h.get("w", 0))
		var plek := _haak_punt(i, lay)
		var titel := "leeg haakje" if leeg else _nr_tekst(w)
		var id := "sl_h%d" % i
		var idx := i
		var label := str(w)
		if leeg:
			label = "__" if i == gat else "?"
		ctx.hotspots.maak({
			"id": id, "kamer": ctx.kamer,
			"x": plek["x"], "z": plek["z"], "y": plek["y"],
			# `midden` + `vast`: het plaatje staat precies op zijn mikpunt en
			# wijkt nooit.  De rij ÍS de som (de kaart schrijft haar alleen na),
			# dus ze hoort bij de vaste laag: de kaart kiest eerst, de rij daarna
			# en al het andere gaat eromheen.  Een band per plaatje laten kiezen
			# trekt de rij juist uit elkaar — elk plaatje kiest dan zijn eigen
			# band, en dan is de rekenrij geen rij meer.  Dat de rij van geen
			# enkel voorwerp iets afdekt is de taak van `_opbouw`.
			"kind": "drop", "drop": DROP, "data": {"i": idx}, "op": "midden",
			# aan de muur hangt een plaatje vlak bij het bord, de koffer of het
			# bankje: het hoort bij geen van die dingen, dus het tilt zich er
			# ook niet van af
			"geen_vlak": str(lay.get("modus", "")) == "wand",
			"vast": true, "prio": 12, "titel": titel,
			# wave 2, R4: hanging the key on an empty hook is checked against
			# its number — maths; reading a plate aloud (or the "choose first"
			# nudge before the number is chosen) is a free action
			"reken": leeg and hang, "vrij": not (leeg and hang),
			"icoon": "🔑" if not str(h.get("sleutel", "")).is_empty() else "",
			"label": label,
			"aan": func(_s) -> void: _tik_haak(idx),
			"val": func(_lading, _data) -> void: _hang(idx),
		})
		var gloeit := leeg and (hang or i == gat)
		_kleur_haak(id, gloeit or _licht == i, drie)


## Het lichtje op een plaatje: het gat dat gevuld moet worden, of het plaatje
## dat het kind zelf aantikte om het voor te lezen.  Nooit na een misser: dan
## lichten er geen buren op (eigenaar 2026-09-24).
func _kleur_haak(id: String, licht: bool, drie: bool) -> void:
	var spot := Hits.spot(id)
	if spot == null or not is_instance_valid(spot.knoop):
		return
	var knop := spot.knoop as Button
	if knop == null:
		return
	if licht:
		knop.add_theme_stylebox_override("normal",
			UiThema.vulling(UiThema.vlak(UiThema.ZON, 16, 2, UiThema.WIT), 8, 6))
		knop.add_theme_stylebox_override("hover",
			UiThema.vulling(UiThema.vlak(UiThema.ZON, 16, 2, UiThema.WIT), 8, 6))
	else:
		knop.remove_theme_stylebox_override("normal")
		knop.remove_theme_stylebox_override("hover")
	if Ui.staand():
		# the numbers of the row ARE the sum: as large as a plate holds
		knop.add_theme_font_size_override("font_size", LETTER_STAAND_DRIE if drie else LETTER_STAAND)
	elif drie:
		knop.add_theme_font_size_override("font_size", maxi(UiThema.VLOER, Ui.maten["klein"] - 1))


## De sleutel bij zijn poot: de sleepbron.  Zolang de gast nog onderweg is naar
## de balie wacht hij op de sleutelplek; zodra de gast er staat schuift hij mee
## en weet de knoppenlaag welke plek ze vrij moet laten.
##
## K1: in de reken-stap draagt de sleutel nog geen getal.  `aantal` is dan 0,
## en `UiBron._get_drag_data` geeft bij `aantal <= 0` geen lading — de sleutel
## is dus ook niet sleepbaar.  Het getal valt niet weg te lezen vóór het antwoord.
func _teken_sleutel(s: Dictionary) -> void:
	if s.is_empty():
		return
	var id := str(s.get("gast", ""))
	var nummer := int(s.get("nummer", 0))
	var reken := _stap() == STAP_REKEN
	var toon := 0
	if not reken:
		toon = _gekozen() if _gekozen() > 0 else nummer
	var wie := str(s.get("naam", ""))
	var titel := ("de sleutel van %s: %s" % [wie, KIES_WOLK]) if reken \
		else ("de sleutel van %s: %s" % [wie, _nr_tekst(nummer)])
	# upright the key lies still on its own piece of floor: hanging at the guest
	# it jumped from one side of the glass to the other between the two steps
	var staand := Ui.staand()
	var punt := {"x": SLEUTEL_STAAND.x, "z": SLEUTEL_STAAND.y, "kamer": ctx.kamer} if staand \
		else _gast_punt(id, _plek(0.675, 0.975))
	ctx.hotspots.bron(punt, {
		"id": "sl_key", "icoon": "🔑", "aantal": toon, "hand": 0 if reken else 1,
		"hoog": 0.0 if staand else _hoog(0.05),
		"prio": 12, "op": "midden" if staand else "onder", "kamer": ctx.kamer,
		"titel": titel,
		"sleep": DROP, "drop": "", "data": {"nummer": nummer},
		"volg": Callable() if staand else _volg_gast(id),
		# a tap reads the number aloud: a free action (wave 2, R4); dragging it
		# onto a hook is the hook's maths
		"vrij": true,
		"tik": func(_s) -> void: _wijs_aan(),
	})


## Het wolkje boven de kop van de gast: pictogram, nummer én woorden in
## hetzelfde wolkje (HOTEL.md §9).  K1: in de reken-stap zegt het wolkje
## niets over het getal — de gast wacht, hij vraagt het niet.
func _teken_wolk(s: Dictionary, lay: Dictionary) -> void:
	if s.is_empty():
		return
	# K1: in de reken-stap vraagt de kaart zelve al om het getal, en de gast
	# vraagt niets — hij wacht.  Een wolkje boven zijn hoofd moet dan naast de
	# kaart een plekje vinden en drukt op een smal kader tegen de naamplaat
	# aan.  Dus: geen wolkje zolang er alleen gerekend wordt; het komt terug
	# zodra de sleutel in de hand ligt.  Na een misser zegt hij niets extra's
	# (eigenaar 2026-09-24): geen `kijk bij de buren` meer.
	if _stap() == STAP_REKEN:
		return
	var id := str(s.get("gast", ""))
	var wacht := _gast_punt(id, _balieplek())
	ctx.ui.wolk({
		"id": "sl_tag", "kamer": ctx.kamer, "hoog": float(lay.get("wolk_y", DIER_HOOG)),
		"x": wacht["x"], "z": wacht["z"],
		"icoon": "🔑", "klas": "", "prio": 10,
		"volg": _volg_gast(id),
		# upright right at himself: over the row its tail pointed at a plate
		"op": "gast" if Ui.staand() else "auto",
		"getal": int(s.get("nummer", 0)), "tekst": "hang mij op",
	})


## Waar een gast staat, elke beurt opnieuw — met zijn eigen plaatrechthoek, zodat
## de knoppenlaag hem heel laat (world.md §2.10 doet dit voor de naamplaatjes).
##
## Loopt hij op dit moment in een ANDERE kamer (hij komt nog aan de balie aan, of
## hij is net op weg naar zijn bed), dan blijft het wolkje staan waar het stond
## in plaats van met hem mee te verhuizen.  Dat is geen smaakkwestie: een hotspot
## in een andere kamer is onzichtbaar, en een onzichtbare hotspot krijgt van de
## knoppenlaag geen maat — de zin van het wolkje viel dan letter voor letter
## naast het scherm (gemeten in de browserproef, 1024 x 768).
func _volg_gast(id: String) -> Callable:
	return func() -> Dictionary:
		var d = World.dier(id)
		if d == null or d.kamer != ctx.kamer:
			return {}
		return {"x": d.x, "z": d.z, "kamer": ctx.kamer, "vlak": World.vlak_van_dier(id)}


## De plek van een gast in DEZE kamer; staat hij er niet, dan de wachtplek.
func _gast_punt(id: String, terug: Vector2) -> Dictionary:
	var d = ctx.wereld.dier(id)
	if d == null or d.kamer != ctx.kamer:
		return {"x": terug.x, "z": terug.y, "kamer": ctx.kamer}
	return {"x": d.x, "z": d.z, "kamer": ctx.kamer}


## De plaatjes met het lampje boven de deuren in de gang: één per kamer, met de
## nummers van de sleutels die daar zijn opgehangen.
func _deur_plaatjes() -> void:
	var gang := Rooms.get_kamer("gang")
	if gang == null:
		return
	var per: Dictionary = {}
	for s in _sleutels():
		var sl: Dictionary = s
		if not bool(sl.get("op", false)):
			continue
		var g: Dictionary = ctx.state.gast_van(str(sl.get("gast", "")))
		if g.is_empty() or str(g.get("kamer", "")).is_empty():
			continue
		var kamer := str(g["kamer"])
		if not per.has(kamer):
			per[kamer] = {"nrs": [], "namen": []}
		(per[kamer]["nrs"] as Array).append(str(int(sl.get("nummer", 0))))
		(per[kamer]["namen"] as Array).append(str(sl.get("naam", "")))
	for naar in gang.deur_punten.keys():
		var dp: Dictionary = gang.deur_punten[naar]
		var id := "sl_deur_%s" % str(naar)
		if not per.has(naar):
			ctx.ui.getal_tag({"x": 0.0, "z": 0.0}, null, {"id": id, "kamer": "gang"})
			continue
		var q: Dictionary = per[naar]
		ctx.ui.getal_tag({"x": float(dp.get("x", 0.0)), "z": float(dp.get("z", 0.0))},
			"💡 " + " · ".join(q["nrs"]),
			{"id": id, "kamer": "gang", "y": 26.0, "prio": 6,
			"vlak": World.vlak_van_deur("gang", str(naar)),
			"titel": "%s slaapt hier: %s" % [" en ".join(q["namen"]), " en ".join(q["nrs"])]})

# ------------------------------------------------------------------- spelen

## Een tik op de sleutel leest het getal voor — als kort wolkje van 1,6 s,
## want `Ui.spreek()` is in deze run een lege huls (K1 punt 7).  In de
## reken-stap verraadt de sleutel niets: de tik vraagt om eerst het getal te
## kiezen.
func _wijs_aan() -> void:
	var s := _sleutel_nu()
	if s.is_empty():
		return
	if _stap() == STAP_REKEN:
		_kort_wolkje("sl_wijs", KIES_WOLK, "hulp")
		return
	var nummer := int(s.get("nummer", 0))
	_kort_wolkje("sl_wijs", _verdieping(nummer)
		if str(_p.get("variant", "")) == "kamers" else str(nummer), "")


func _tik_haak(i: int) -> void:
	var b := _bord_nu()
	var haken := _haken(b)
	if i < 0 or i >= haken.size():
		return
	var h: Dictionary = haken[i]
	if _is_leeg(h) and not _sleutel_nu().is_empty():
		_hang(i)
		return
	# een plaatje met een getal: tikken laat het oplichten en leest het voor
	_licht = i
	_teken()
	var h_nummer := int(h.get("w", 0))
	var tekst := _verdieping(h_nummer) if str(_p.get("variant", "")) == "kamers" \
		else str(h_nummer)
	var h_punt := _haak_punt(i, _lay)
	ctx.ui.wolk({"id": "sl_lees", "kamer": ctx.kamer, "hoog": 46.0, "prio": 13,
		"x": float(h_punt.get("x", 0.0)), "z": float(h_punt.get("z", 0.0)),
		"icoon": "🔑", "tekst": tekst, "klas": ""})
	_lees_wolk_weg()


func _lees_wolk_weg() -> void:
	if not await na(WOLK_KORT):
		return
	ctx.ui.wolk_weg("sl_lees")
	ctx.wereld.vuil()


## De sleutel ophangen: slepen naar een haakje of erop tikken met de sleutel in
## je hand.  Bezet of het verkeerde getal is een misser — nooit een straf.
## K1: zolang het getal niet gekozen is doet een hang niets; de tik vraagt om
## eerst te kiezen en er wordt niets geteld.
func _hang(i: int) -> void:
	var b := _bord_nu()
	var haken := _haken(b)
	var s := _sleutel_nu()
	if s.is_empty() or i < 0 or i >= haken.size():
		return
	if _stap() == STAP_REKEN:
		_kort_wolkje("sl_wijs", KIES_WOLK, "hulp")
		return
	var h: Dictionary = haken[i]
	if not str(h.get("sleutel", "")).is_empty():
		_mis(i)
		return
	if int(h.get("w", 0)) == int(s.get("nummer", 0)):
		_goed(i)
	else:
		_mis(i)


func _goed(i: int) -> void:
	var b := _bord_nu()
	var h: Dictionary = _haken(b)[i]
	var s := _sleutel_nu()
	var gast := str(s.get("gast", ""))
	var nummer := int(s.get("nummer", 0))
	h["sleutel"] = gast
	s["op"] = true
	# the key on its own number: a right answer that is not a `goed: n` strip
	ctx.reken_goed()
	_licht = i
	ctx.snd.sleutel()
	ctx.snd.ja()
	var nu := Time.get_ticks_msec()
	ctx.state.tel(int(s.get("mis", 0)) == 0, maxi(0, nu - int(_p.get("t0", nu))))
	_p["t0"] = nu
	_naar_kamer(gast, true)
	var vorige_bord := int(s.get("bord", 0))
	_p["nu"] = int(_p.get("nu", 0)) + 1
	var volgende := _sleutel_nu()
	# B2: zodra de hand naar een ander bord gaat laat het lichtje achter — anders
	# blijft het plaatje van het vorige bord lichten terwijl de sleutel ergens
	# anders ligt.
	if volgende.is_empty() or int(volgende.get("bord", -1)) != vorige_bord:
		_licht = -1
	# K1: elke nieuwe sleutel begint weer bij de vraag naar het getal
	_p[STAP_KEY] = STAP_REKEN
	_p["gekozen"] = 0
	if volgende.is_empty():
		_teken()
	else:
		# de volgende gast komt naar de balie; zijn vraag komt als hij er staat
		ctx.speelt(str(volgende.get("gast", "")))
		_haal_gast()
	# de gast die net zijn sleutel kreeg loopt weg: kort wolkje mee
	var afscheid := _gast_punt(gast, _balieplek())
	ctx.ui.wolk({"id": "sl_af", "kamer": ctx.kamer, "hoog": 40.0, "prio": 13,
		"x": afscheid["x"], "z": afscheid["z"],
		"icoon": "💤", "getal": nummer, "tekst": "naar mijn kamer", "klas": "goed",
		"volg": _volg_gast(gast)})
	_wolk_weg_straks()
	if not volgende.is_empty():
		State.bewaar()
		return
	_klaar()


func _wolk_weg_straks() -> void:
	if not await na(WACHT_AF):
		return
	ctx.ui.wolk_weg("sl_af")
	ctx.wereld.vuil()


## Een misser: geteld (voor het adaptieve signaal), een zachte "nee", de
## sleutel glijdt terug, het haakje wiebelt — en de gast aan de balie is even
## sip met `🔄 Nog een keer`.  Er licht niets op en er komt niets bij
## (eigenaar 2026-09-24: "geef geen hulp na fouten"); in de reken-stap deed de
## strook van `Ui` de sip al, en dan is dit tweede verzoek een no-op.
func _mis(i: int) -> void:
	var s := _sleutel_nu()
	_p["missers"] = int(_p.get("missers", 0)) + 1
	if not s.is_empty():
		s["mis"] = int(s.get("mis", 0)) + 1
	ctx.snd.zacht()          # de zachte "nee", nooit een zoemer (F5)
	ctx.snd.terug()          # de sleutel glijdt terug
	if _licht >= 0:
		# het plaatje dat het kind net liet voorlezen gaat weer uit
		_licht = -1
		_teken_haken(_bord_nu(), _lay)
	_wiebel(i)
	ctx.ui.misser(_kaart, str(s.get("gast", "")))
	State.bewaar()


## Het haakje wiebelt even; de sleutel blijft in je hand.  In rustmodus staat
## het stil, net als de CSS-animatie in de HTML.
func _wiebel(i: int) -> void:
	if ctx.wereld.rust() or Ui.rust_modus():
		return
	var spot := Hits.spot("sl_h%d" % i)
	if spot == null or not is_instance_valid(spot.knoop):
		return
	var knop := spot.knoop
	knop.pivot_offset = knop.size * 0.5
	var tw := knop.create_tween()
	tw.tween_property(knop, "rotation", 0.10, 0.06)
	tw.tween_property(knop, "rotation", -0.10, 0.10)
	tw.tween_property(knop, "rotation", 0.0, 0.08)


func _klaar() -> void:
	_p["klaar"] = true
	_af = true
	ctx.taak_klaar(TAAK, {"sterren": 1})
	ctx.snd.tover()
	State.bewaar()
	_teken()
	# de finale in de gang: daar hangen de plaatjes met de lampjes boven de deuren
	ctx.wereld.naar("gang")
	Hotel.render()
	var kist: Dictionary = ctx.wereld.mik("kist", "gang")
	ctx.ui.wolk({"id": "sl_klaar", "kamer": "gang",
		"x": float(kist.get("x", 0.0)), "z": float(kist.get("z", 0.0)),
		"hoog": 24.0, "icoon": "⭐", "tekst": "alle sleutels hangen",
		"klas": "goed", "prio": 13,
		"tik": func(_s) -> void: ctx.sluit()})
	if not await na(WACHT_EIND):
		return
	if _af:
		ctx.sluit()

# ------------------------------------------------------------------- kader

## Kantelt het scherm, dan is het kader anders en hoort de opstelling opnieuw
## gekozen te worden — net als het cijferpad van `Ui` wachten we tot de wereld
## haar nieuwe maat heeft genomen (220 ms, games-a.md §8 punt 8).
func _op_kader(_rect: Rect2, _schaal: Dictionary) -> void:
	_kader_teller += 1
	var mijn := _kader_teller
	if not await na(WACHT_KADER):
		return
	if mijn == _kader_teller and not _p.is_empty():
		_teken()

# ------------------------------------------------------- voor de speeltest

## De stand van deze beurt, zodat een test hem kan nalezen zonder in de
## interne velden te graaien.
func debug() -> Dictionary:
	return {"bord": _p, "opbouw": _lay,
		"licht": _licht,
		"stap": _stap(), "gekozen": _gekozen(), "gat": _gat_nu(),
		"hulp_tekst": _hulp_tekst(),
		"rij_tekst": _rij_tekst(_bord_nu()), "bord_plek": _bord_plek}
