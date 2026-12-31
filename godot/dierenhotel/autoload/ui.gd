extends Node
## Ui — cards, bubbles, choice strips, name plates, toasts and sheets.  Autoload #6.
## Port of `demos/dierenhotel/ui.js` + `style.css` (world.md §5.5-5.7, §6;
## art-sound-rules.md §16).
##
## Everything a child reads is built here, from Control nodes with Containers,
## so the HTML measure-and-shove machinery is gone: `get_combined_minimum_size()`
## is synchronous, which is what lets `Hits` place buttons in one pass and lets a
## choice strip pick its short words before the first frame instead of 140 ms
## after it.
##
## This module also owns the theme (`ui/thema.gd`).  That is deliberate: in the
## HTML a game's own inline `font-size` escaped the 12 px floor; here there is
## exactly one place where a child-facing size is decided, and a game cannot
## reach past it (architecture.md §1.3 point 5).

const TEKST_VLOER := UiThema.VLOER   ## px; never below this (HOTEL.md §9)
const TAP := UiThema.HOT             ## px; minimum tap target (44 below 360 px)
const TOAST_MS := 2600
const PLAAT := "naam_"               ## hotspot id prefix of a name plate
const MIS_WOLK := "mis_"             ## hotspot id prefix of the miss bubble (S5)
const MIS_DIER := "dier_"            ## the stand-in card of a miss without a card
const MIS_BOVEN := 10.0              ## voxels over a card's aim for the bubble without an animal
## ~2 s of `sip` at World.TIK = 1/15 s: since 2026-09-24 the sulk is the whole
## answer to a miss (no help follows it), so it stays a little longer than the
## lock of the strip.
const SIP_TIKKEN := 30
const MIS_PAUZE := 1.2               ## s the answer strip is locked after a miss
const DUTJE_WOLK := "dutje_"         ## hotspot id prefix of the nap bubble (`UiDutje`)
const DUTJE_META := "dutje"          ## on a card the nap holds shut
const OPEN_META := "open_s"          ## on a card: when its strip opened (`UiDutje.is_snel`)
const MISSERS_META := "missers"      ## on a card: its misses so far (`UiDutje.mis`)
const KEUZES_META := "keuzes_n"      ## on a card: how many answers its strip shows
const SLEUTEL_META := "dutje_sleutel"  ## on a card: its question for `UiDutje.wissel` (id|goed, or id)
const STROOK_META := "strook_o"      ## on a card: how its strip was made, to make it again after a nap
const VOET_META := "voet"            ## on a card: upright it stands at the foot of the panel
const WISSEL_META := "dutje_wissel"  ## on the card whose question put the animal to sleep

## The breakpoint moved: the chrome rebuilds its own labels at the new size.
signal thema_veranderd()
## A sum card was opened — the shell reports it as one `[probe]` line, which is
## how the browser probe knows a tap really produced a card (I1 finding 1).
signal kaart_geopend(id: String)
## The coin badge hides its number (`zet_munten_geheim`), or shows it again.
signal munten_geheim_veranderd(aan: bool)

## True while a card on screen ASKS how many coins there are (the furniture
## book's "💰 Hoeveel euro heb je?"): the 💰 badge in the top bar would give the
## answer away, so it shows "💰 ?" (play test 2026-12-17).  The game that asks
## sets it and takes it away; `Games.spel_gestopt` takes it away for sure.
var munten_geheim := false

func zet_munten_geheim(aan: bool) -> void:
	if aan == munten_geheim:
		return
	munten_geheim = aan
	munten_geheim_veranderd.emit(aan)

var knoplaag: Control = null     ## hotspot layer, exactly over the world frame
var naamlaag: Control = null     ## name plates
var toastlaag: Control = null
var bladlaag: Control = null     ## modal sheets
var vanglaag: Control = null     ## drop catch areas, UNDER the buttons
var balklaag: UiRekenbalk = null ## the maths bar of PLAN.md §3.1, UNDER the buttons

var thema: Theme = null
var maten: Dictionary = {}
var _basis := 18
var _ruim := false   ## the frame has room for the world's bigger words
var _tap := UiThema.HOT
var _toast_tijd := 0.0
var _toast: Control = null
var _blad: UiBlad = null
var _kaarten: Dictionary = {}    ## card id -> Kaart, for the frame-change rebuild
var _naamplaten: Dictionary = {} ## id -> UiNaamplaat
var _wortels: Array[Control] = []  ## the Controls the theme is stamped on
var _scherm := Vector2.ZERO        ## the CSS size of the whole screen, from the shell
var _rust := false
## Against guessing (owner, 2026-11-19): the meter and the nap, `ui/dutje.gd`.
var dutje := UiDutje.new()
## Voorlezen (2026-12-17): a tap on a card's sentence reads it aloud,
## `ui/voorlezen.gd`.  A child node, because it asks the browser for its voices
## again until they come.
var voorlezen := UiVoorlezen.new()
## Zeggen (2026-12-28): the ear for an answer that is SAID, `ui/spraak.gd`.
var spraak := UiSpraak.new()
var _dutje_nr := 0                 ## counts the naps; a wake-up timer of an older one does nothing
var _dutje_kaarten: Dictionary = {}  ## card id -> Kaart the nap holds shut

# ------------------------------------------------------------------- opzet

func _ready() -> void:
	_bouw_thema(18)
	# a nap that was running when the page went away goes on (`UiDutje.lees`)
	dutje.lees()
	if dutje.slaapt():
		_dutje_nr += 1
		_dutje_wekker(_dutje_nr)
	if OS.has_feature("web"):
		var uit = JavaScriptBridge.eval("matchMedia('(prefers-reduced-motion: reduce)').matches", true)
		_rust = bool(uit) if uit != null else false
	World.kader_veranderd.connect(_op_kader_veranderd)
	Snd.gespeeld.connect(_op_geluid)
	add_child(voorlezen)
	voorlezen.veranderd.connect(_ververs_sprekers)

## Registered by `scenes/main.tscn` at boot.
##
## `balk_l` is the sixth and optional layer: the paper of the maths bar.  It is
## optional because the thirteen test files that register their own plain
## `Control` do not build one — and they do not need to, because every number
## in §3.1 is derived from the frame, not from this node.
func registreer_lagen(knop: Control, naam: Control, toast_l: Control,
		blad_l: Control = null, vang_l: Control = null,
		balk_l: UiRekenbalk = null) -> void:
	knoplaag = knop
	naamlaag = naam
	toastlaag = toast_l
	bladlaag = blad_l
	vanglaag = vang_l
	balklaag = balk_l

## Which layer a hotspot Control belongs in.  Everything is a button over the
## world; a name plate is the exception — it lives UNDER the buttons so a finger
## always reaches the button, and it is not clickable at all (world.md §2.10).
func laag_voor(kind: String) -> Control:
	if kind == "naam" and naamlaag != null and is_instance_valid(naamlaag):
		return naamlaag
	return knoplaag

# --------------------------------------------------------------- rekenbalk
#
# PLAN.md §3.1 — the maths bar as a card dock.  Everything in this section is
# a PURE function of the frame and of the card that is docked, and of nothing
# else.  That is the property the whole design turns on: `World.zet_balk()`
# changes the SCALE of the world, so if the height of the bar were measured
# from what the world looks like after that rescale, the two would chase each
# other forever.  The reverted attempt of 2026-09-19 (`0ba9e63`) did exactly
# that and grew the bar to 48 % of the frame.
#
# The owner's rule of 2026-09-19: the bar may only cost the world space while
# a card really stands in it.  With nothing docked `balk_kost()` is 0 and the
# world is fitted into the whole frame, exactly as it was before the bar was
# invented — which is why every existing test still sees the old numbers.
#
# The card does not "ask" to be docked and the bar does not reach for it.  The
# dock is decided here, from the priority the card already carries, and `Hits`
# only ever asks two questions: is the bar on (`balk_aan`), and where does my
# kind belong on it (`balk_plek`).

## §3.1: the bar never takes more than a third of the frame.  The owner keeps
## two thirds of the screen for the hotel, whatever is standing in the bar.
const BALK_DAK := 0.34
## Air between the edge of the paper and whatever stands on it.  Two units,
## not four, because the difference decides whether a card that grew a worked
## example still fits under the third-of-the-frame ceiling on a tablet: at 4
## the stack is 220 in a 990x637 frame whose cap is 216 and the bar lets go
## exactly when the child needs it most; at 2 it is 216 and it docks.
const BALK_LUCHT := 2.0
## Air between the card and the answer strip under it.
const BALK_GAT := 8.0
## How many bands of the hit grid the room must keep above the bar.  The bar
## is not the only thing that wants the bottom of the frame: every game hangs
## its own buttons there, and a button is 52 units tall (`Hits.RIJ`, the 48
## px tap target plus its air) and does not shrink when the world does.
## Five is the least a room needs to lay its rows out without them climbing
## over each other — measured, not guessed: at 740x360 a 122 unit bar leaves
## 238 units, four and a half bands, and the bed rows overlap by 2500 px and
## come home `krap`.  The 0.34 ceiling of §3.1 alone lets that bar in; this
## one does not.
const WERELD_BANDEN := 5

var _balk_kaart := ""     ## id of the card that owns the bar right now, "" = none
var _balk_kost := 0.0     ## what the bar costs the world; cached, see _balk_herstel
var _balk_zij := 0.0      ## the WIDTH the side bar costs (`zij`); 0 in the tall bar
var _balk_stil := 0       ## > 0: cards are swapping, do not rescale mid-swap
var _balk_tellingen := 0  ## how often the bar was recomputed; `test_balk.gd`
                        ## counts these to prove nothing recomputes per frame

## The design height of the bar for the frame as it stands: the table of
## §3.1, already clamped to `BALK_DAK` by `UiThema.balk_maten()`.  This is
## what the bar WANTS; `balk_kost()` is what it actually takes.
func balk_hoog() -> float:
	var k := World.kader_rect()
	if k.size.x < 1.0 or k.size.y < 1.0:
		return 0.0
	return float(balk_maten_nu()["hoog"])

## `hoog` stacks the card over its strip along the bottom; `zij` stacks them in
## a column along the right edge of a frame that is short in the tall direction
## (a phone on its side, `UiThema.balk_vorm`).
func balk_vorm() -> String:
	var k := World.kader_rect()
	if k.size.x < 1.0 or k.size.y < 1.0:
		return "hoog"
	return "staand" if staand() else UiThema.balk_vorm(k.size)

## The most the bar may ever take of this frame.
func balk_dak() -> float:
	if staand():
		return paneel_rect().size.y
	return floorf(World.kader_rect().size.y * BALK_DAK)

## The most the bar may take AND leave the room able to place its own
## buttons.  The real ceiling: `balk_dak()` protects the child's view of the
## hotel, this protects the hotel's own tap targets.  On a short landscape
## frame the two disagree, and this one wins — the bar lets go.
func balk_ruimte() -> float:
	return maxf(0.0, World.kader_rect().size.y - float(WERELD_BANDEN * Hits.RIJ))

# ... on an upright phone (`UiThema.is_staand`) the bar is a PANEL that never
# goes away: the frame under the room, with a border that stands still.  To the
# world it is a bar with a constant cost, so nothing rescales when a card comes
# or goes and no `kader_veranderd` is sent for one.

## A game runs: the panel is one sum high and the room part gets the rest, for
## the game's big board (`UiThema.PANEEL_SPEL`).  Set by `Games` BEFORE the
## game lays itself out, never from `spel_gestart`.
var _staand_spel := false
var _trap := 0                    ## the rung of `UiThema.STAAND_TRAPPEN` in use
var _trap_kaart := 0              ## ... chosen for this `Kaart` (its instance id)
var _trap_kader := Vector2.ZERO   ## ... on a panel of this size
var _strook_hoog := 0.0           ## the strip's height, kept after its card is ticked

## An answer strip was laid out again after it opened (another rung): the probe
## has to hear where its buttons are now.
signal strook_verlegd(kaart_id: String)
## The strip of this card is a board that was built, opened again or answered
## (`UiKeuzes`): the shell reports where it is, for `tools/speel.js`.
signal bord_veranderd(kaart_id: String)

func staand() -> bool:
	return UiThema.is_staand(World.kader_rect().size)

func zet_staand_spel(aan: bool) -> void:
	if aan == _staand_spel:
		return
	_staand_spel = aan
	if staand():
		_balk_herstel()

## The panel under the room, and the room above it.  Outside `staand` there is
## no panel and the room is the whole frame.
func paneel_rect() -> Rect2:
	var k := World.kader_rect()
	if not UiThema.is_staand(k.size):
		return Rect2()
	var h := UiThema.kamer_hoog(k.size, _staand_spel)
	return Rect2(k.position + Vector2(0.0, h), Vector2(k.size.x, k.size.y - h))

## The height of the buttons `Hits` put at the foot of the panel under a card
## that has no answer strip (`paneel: true`): the card is centred over them.
var _paneel_voet := 0.0

func zet_paneel_voet(h: float) -> void:
	if is_equal_approx(h, _paneel_voet):
		return
	_paneel_voet = h
	# the card over those buttons is written again: they take their height from it
	_trap_kaart = 0
	if balk_kaart() != "":
		_balk_herstel.call_deferred()

## A card that asked to stay by its own thing (`balk: false`).
func kaart_los(id: String) -> bool:
	var k = _kaarten.get(id)
	return k != null and (k as Kaart).geen_balk

func kamer_deel() -> Rect2:
	var k := World.kader_rect()
	return Rect2(k.position, Vector2(k.size.x, k.size.y - paneel_rect().size.y))

## The measures a card and its strip take in the bar of the frame as it stands:
## the table of §3.1, or the rung of the panel.
func balk_maten_nu() -> Dictionary:
	var k := World.kader_rect().size
	return UiThema.staand_maten(k, _trap, _staand_spel) if UiThema.is_staand(k) \
		else UiThema.balk_maten(k)

## The panel of an upright phone: which card owns it and on which rung.  The
## card always docks: the ladder goes down until card and answers fit, and the
## last rung stands there whatever happens.  Within one card it only goes DOWN
## (a help line, a second sentence), so letters never flicker back and forth.
func _bepaal_staand() -> float:
	var k := World.kader_rect().size
	var oud := _balk_kaart
	_balk_kaart = balk_kandidaat()
	_balk_zij = 0.0
	_balk_kost = paneel_rect().size.y
	var kaart = _kaarten.get(_balk_kaart)
	# the instance, not the id: a game asks its next question under the same id
	var wie: int = 0 if kaart == null else int((kaart as RefCounted).get_instance_id())
	var vak := Vector2(k.x, _balk_kost)
	var trap_was := _trap
	var zelfde := wie == _trap_kaart and vak == _trap_kader
	if not zelfde:
		_trap = 0
		_strook_hoog = 0.0
		_trap_kaart = wie
		_trap_kader = vak
	if oud != _balk_kaart:
		_zet_balk_render(oud, false)
	_zet_naast(0.0)
	if _balk_kaart != "":
		var bord := _strook_bord()
		var kn := balk_kaart_node()
		# the board in the sum line first (see `_inlijn`)
		_inlijn = bord != null and kn != null and kn.inlijn_kan() \
			and _inlijn_nee.get(bord.get_instance_id(), Vector2.ZERO) != k
		if kn != null and bord != null and (not _inlijn or not zelfde or kn.inlijn() == Vector2.ZERO):
			kn.zet_inlijn(bord.maat_vlak("min") if _inlijn else Vector2.ZERO)
		while true:
			_zet_balk_render(_balk_kaart, true)
			if _inlijn:
				kn.houd_inlijn()
			var sm := _strook_mat()
			if _inlijn:
				_strook_hoog = 0.0
			elif sm.y > 0.0:
				_strook_hoog = sm.y
			var past := _past_staand(k)
			if bord != null and not past and _trap >= VLAK_TRAP:
				# No room for the board, even with the smallest letters a board is
				# worth: first the least boxes, from the top rung again; then out of
				# the sum line to a row of its own under the card, roomy and then
				# tight; then this card keeps its four buttons.
				if bord.maak_krap():
					if _inlijn:
						kn.zet_inlijn(bord.maat_vlak("min"))
				elif _inlijn:
					_inlijn_nee[bord.get_instance_id()] = k
					_zet_inlijn(false)
					bord.maak_ruim()
				else:
					bord.laat_vlak_los()
					bord = null
				_trap = 0
				continue
			if _trap >= UiThema.STAAND_TRAPPEN.size() - 1 or past:
				break
			_trap += 1
		if not zelfde:
			_zin_op_een_regel(k)
		_vlak_rek()
		if zelfde and _trap != trap_was and balk_strook_node() != null:
			strook_verlegd.emit(_balk_kaart)
	if balklaag != null and is_instance_valid(balklaag):
		balklaag.queue_redraw()
	return _balk_kost

func _past_staand(k: Vector2) -> bool:
	return balk_nodig("min") <= _balk_kost \
		and balk_breed_nodig("min") - 2.0 * BALK_LUCHT <= k.x - 2.0 * UiThema.PANEEL_ZIJ + 0.5

# ------------------------------------------------- het bord in de balk (2026-12-28)

## A number card's strip that is a BOARD — a slate to write the answer on or a
## microphone to say it into (`UiKeuzes.schrijf`, `hotel/antwoord.gd`) — takes
## another place in the bar than four buttons do.  The fit is measured with the
## board at its least; where the bar then has more, the board grows into it
## (`_vlak_rek`); where it does not fit at all the strip is four buttons again
## (`UiKeuzes.laat_vlak_los`).  In the tall bar of a tablet the board stands
## BESIDE the card (`_naast`): the bar keeps its height and the boxes are as
## big as a finger wants them.
const NAAST_GAT := 16.0
## On the panel of an upright phone the letters go down this many rungs for a
## board (to a sentence of 18), not further.
const VLAK_TRAP := 4
## The part of the tall bar's width a board beside the card takes at most.
const NAAST_DEEL := 0.42
## On the PANEL of an upright screen the board stands IN the card's sum line,
## where the answer box was (`UiSomkaart.zet_inlijn`, 2026-12-28): "6 × 7 =" and
## then the slate.  That costs one row less than a box over a board, so a card
## of two sentences keeps its slate on a panel of 200 units.  Where the sum and
## the least board are wider than the card together, the board stands under the
## card as before (`_inlijn_nee`), and where that does not fit it is buttons.
var _inlijn := false
var _inlijn_nee := {}        ## strip instance id -> the frame on which the sum line had no room

func balk_inlijn() -> bool:
	return _inlijn

func _zet_inlijn(aan: bool) -> void:
	_inlijn = aan
	if not aan:
		var k := balk_kaart_node()
		if k != null:
			k.zet_inlijn(Vector2.ZERO)

## The docked card's measure: with the board in its sum line at its least when
## the fit is measured (`soort` "min"), as it stands otherwise.
func _kaart_mat(soort := "") -> Vector2:
	var k := balk_kaart_node()
	if k == null:
		return Vector2.ZERO
	if _inlijn and soort == "min":
		return k.maat_inlijn(_strook_mat("min"))
	return k.maat_balk()

var _naast := false
var _naast_ruimte := 0.0     ## the width kept beside the docked card for its board (with the gap)
var _naast_nee := {}         ## strip instance id -> the frame on which beside did not fit

## What the docked card gives up of the bar's width for the board beside it.
func balk_naast_ruimte() -> float:
	return _naast_ruimte

func _zet_naast(ruimte: float) -> void:
	_naast = ruimte > 0.0
	if is_equal_approx(ruimte, _naast_ruimte):
		return
	_naast_ruimte = ruimte
	var k := balk_kaart_node()
	if k != null:
		k.herzie_balk_breed()

## The docked candidate's strip when it wants to be a board, else null.
func _strook_bord() -> UiKeuzes:
	var s := balk_strook_node()
	if s is UiKeuzes and (s as UiKeuzes).wil_vlak():
		return s as UiKeuzes
	return null

## The board stands beside the card (the tall bar of a wide frame).
func balk_naast() -> bool:
	return _naast

## Give the docked board the height (and beside the card: the width) the bar
## has for it.
func _vlak_rek() -> void:
	var s := balk_strook_node()
	if not (s is UiKeuzes) or not (s as UiKeuzes).heeft_vlak():
		return
	var k := balk_kaart_node()
	if k == null:
		return
	var km := k.maat_balk()
	var kader := World.kader_rect().size
	var hoog := 0.0
	var breed := INF
	if staand() and _inlijn:
		# in the sum line: the height the panel has beside the sentences, the
		# width the card has beside the sum
		var rest := k.inlijn_rest()
		var voet := (_paneel_voet + _balk_gat()) if _paneel_voet > 0.0 else 0.0
		hoog = _balk_kost - (UiThema.PANEEL_ZIJ * 0.5 + rest.y + voet + UiThema.PANEEL_VOET)
		breed = rest.x
		(s as UiKeuzes).rek_vlak(hoog, breed)
		k.zet_inlijn((s as UiKeuzes).maat_balk())
		return
	if staand():
		hoog = _balk_kost - (UiThema.PANEEL_ZIJ * 0.5 + km.y + _balk_gat() + UiThema.PANEEL_VOET)
	elif _balk_zij > 0.0:
		hoog = kader.y - km.y - _balk_gat() - 2.0 * BALK_LUCHT
	elif _naast:
		hoog = _balk_kost - 2.0 * BALK_LUCHT
		breed = kader.x - 4.0 * BALK_LUCHT - km.x - NAAST_GAT
	else:
		hoog = _balk_kost - km.y - _balk_gat() - 2.0 * BALK_LUCHT
	if (s as UiKeuzes).rek_vlak(hoog, breed) and staand():
		_strook_hoog = _strook_mat().y

## A new card whose sentence breaks with a word or two on a line of their own
## ("Hoeveel punten in het vak van / 4?") goes one or two rungs down when the
## sentence then stands on fewer lines: a child reads a line, not a letter size.
## Only to a rung with the answers in the same form, and never under 18.
func _zin_op_een_regel(k: Vector2) -> void:
	var kaart := balk_kaart_node()
	if kaart == null:
		return
	var was := _trap
	# ... and when only a smaller letter leaves room for the 🔊 after the sentence:
	# a child who reads slowly needs that more than two points of letter
	var keur := func() -> int:
		var kn := balk_kaart_node()
		return kn.zin_regels() * 2 + (0 if not voorlezen.kan() or kn.toont_spreker() else 1)
	var laagst: int = keur.call()
	var beste := was
	var vorm := int(UiThema.STAAND_TRAPPEN[was]["kolommen"])
	for t in range(was + 1, UiThema.STAAND_TRAPPEN.size()):
		var trap: Dictionary = UiThema.STAAND_TRAPPEN[t]
		if int(trap["zin"]) < 18:
			break
		if int(trap["kolommen"]) != vorm:
			continue
		_trap = t
		_zet_balk_render(_balk_kaart, true)
		if int(keur.call()) < laagst and _past_staand(k):
			laagst = keur.call()
			beste = t
	if _trap != beste:
		_trap = beste
		_zet_balk_render(_balk_kaart, true)
	var st := _strook_mat()
	if st.y > 0.0 and not _inlijn:
		_strook_hoog = st.y

## The card that owns the bar: the open card with the highest `prio`, newest
## first among equals.  `""` while nothing is docked.
func balk_kaart() -> String:
	return _balk_kaart

## The Control that draws the docked card.  `_kaarten` holds the `Kaart`
## wrapper, not the node — the node lives on the spot, which is also the only
## place that knows whether it is still alive.
func balk_kaart_node() -> UiSomkaart:
	if _balk_kaart == "":
		return null
	var s = Hits.spot(_balk_kaart)
	if s == null or not is_instance_valid(s.knoop):
		return null
	return s.knoop as UiSomkaart

## The answer strip that hangs on the docked card, or `null`.
##
## `Hits.Spot` is an inner class of the `Hits` script and `Hits` is reached by
## its autoload name, not by a `class_name`, so the spot is held untyped here.
func balk_strook_node() -> Control:
	if _balk_kaart == "":
		return null
	var s = Hits.spot(_balk_kaart + "_keuzes")
	if s == null:
		return null
	var knoop = s.knoop
	return (knoop as Control) if knoop != null and is_instance_valid(knoop) else null

## The real minimum size of a card, help line included.
##
## A `Label` under `AUTOWRAP_WORD_SMART` reports its LONGEST WORD as its
## minimum width, so an unwrapped help line inflates the card's own minimum
## into a tower of one word per line — 551 units for a card that draws 114.
## The theme's `wrap_hoogte()` is the honest measure, at the width the card
## is actually drawn.
func kaart_mat(k: UiSomkaart) -> Vector2:
	# A card that stands IN the bar measures itself the way the bar reserved
	# it (`maat_balk()`): one number for the fit and for the placement, so
	# the paper always encloses the card it is holding (B4).  The floating
	# card below keeps its own help-line gap; the bar's stack has none.
	if k.in_balk:
		return k.maat_balk()
	# `Hits` writes the size it placed a card at back into
	# `custom_minimum_size` (hits.gd:418), so a card that was once measured
	# while its help line was laid out at a narrow width carries that number
	# forever.  Clear the pin for the measure or the card can never shrink
	# again, and the second question of the zwembad turn is 40 units taller
	# than the first for no reason at all.
	var pin := k.custom_minimum_size
	k.custom_minimum_size = Vector2.ZERO
	var hulp := k.hulp_label
	var was := hulp != null and hulp.visible
	if hulp != null:
		hulp.visible = false
	var m := k.get_combined_minimum_size()
	if hulp != null:
		hulp.visible = was
	# A help line is as wide as its words, up to the card's own widest: a
	# card narrower than its help line wraps it, draws a line taller than the
	# place it was given, and the answer strip glued under it covers the end
	# of the help ("klopt" on the alarm card, 2026-09-23) — and a card that
	# grows a line per step is what K3 forbade.  The words are measured by the
	# font, never by the Label's own minimum (its longest word, B4).
	if hulp != null and was and not hulp.text.is_empty():
		var f := hulp.get_theme_font("font")
		var sb := k.get_theme_stylebox("panel")
		if f != null:
			var zij := 0.0 if sb == null else sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT)
			var nodig := f.get_string_size(hulp.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				hulp.get_theme_font_size("font_size")).x + zij + 2.0
			m.x = maxf(m.x, minf(nodig, k.breed_max()))
	# The height comes from the theme at the card's own width, not from the
	# Control: a wrapping label left laid out at a width of one (the state a
	# released bar card is in) would answer a tower here (B4).
	m.y = k.inhoud_hoogte(maxf(60.0, m.x))
	k.custom_minimum_size = pin
	return m

## `soort` "" = as it stands; "min" = what the fit is measured with (a board at
## its least, `UiKeuzes.maat_vlak`; a strip of buttons is the same either way).
func _strook_mat(soort := "") -> Vector2:
	var s := balk_strook_node()
	if s == null:
		return Vector2.ZERO
	if s is UiKeuzes:
		return (s as UiKeuzes).maat_balk() if soort.is_empty() else (s as UiKeuzes).maat_vlak(soort)
	return s.get_combined_minimum_size()

## What the docked card and its strip need, in frame units, in the form the
## frame asks for.  `INF` when there is nothing to dock.
func balk_nodig(soort := "") -> float:
	var k := balk_kaart_node()
	if k == null:
		return INF
	var km := _kaart_mat(soort)
	var sm := _strook_mat(soort)
	if _naast and sm.y > 0.0:
		return maxf(km.y, sm.y) + 2.0 * BALK_LUCHT
	if staand():
		# the air of the panel: over the card and between the answers and the
		# game bar, where a finger that lands a little low must hit nothing
		var onder := sm.y if sm.y > 0.0 and not _inlijn else _paneel_voet
		var gat := _balk_gat() if onder > 0.0 else 0.0
		return UiThema.PANEEL_ZIJ * 0.5 + km.y + gat + onder + UiThema.PANEEL_VOET
	if sm.y <= 0.0:
		return km.y + 2.0 * BALK_LUCHT
	return km.y + _balk_gat() + sm.y + 2.0 * BALK_LUCHT

## The width the same stack needs.
func balk_breed_nodig(soort := "") -> float:
	var k := balk_kaart_node()
	if k == null:
		return 0.0
	var km := _kaart_mat(soort)
	var sm := _strook_mat(soort)
	if sm.y <= 0.0 or (_inlijn and staand()):
		return km.x + 2.0 * BALK_LUCHT
	if _naast:
		return km.x + NAAST_GAT + sm.x + 2.0 * BALK_LUCHT
	return maxf(km.x, sm.x) + 2.0 * BALK_LUCHT

## What the bar costs the world RIGHT NOW: 0 while nothing is docked, and 0
## when the frame has no room for the card that would dock.  Never more than
## `balk_dak()`, and never less than the design height of the rung when it is
## on.  Cached; `_balk_herstel()` is what recomputes it.
func balk_kost() -> float:
	return _balk_kost

## What the side bar takes of the frame's WIDTH right now: the column of a
## phone on its side.  0 in the tall bar and while nothing is docked.  A game
## that lays its own things out asks `World.speel_rect()`, which has this taken
## off already.
func balk_zij() -> float:
	return _balk_zij

func balk_aan() -> bool:
	return _balk_kost > 0.0 or _balk_zij > 0.0

## The paper itself.  Empty while the bar is off.
func balk_rect() -> Rect2:
	var k := World.kader_rect()
	if k.size.x < 1.0:
		return Rect2()
	if _balk_zij > 0.0:
		return Rect2(Vector2(k.end.x - _balk_zij, k.position.y), Vector2(_balk_zij, k.size.y))
	if _balk_kost <= 0.0:
		return Rect2()
	return Rect2(Vector2(k.position.x, k.end.y - _balk_kost), Vector2(k.size.x, _balk_kost))

## Does the card in the panel stand at its foot (`somkaart` with `voet: true`)?
func balk_kaart_voet() -> bool:
	var k = _kaarten.get(balk_kaart())
	return k != null and is_instance_valid(k) and bool((k as Object).get_meta(VOET_META, false))

## Where a thing of `kind` ("kaart" | "keuzes") of size `maat` stands on the
## paper.  Everything is anchored to the BOTTOM edge of the bar and grows
## upward, so the strip of answer buttons is always the closest thing to the
## finger.  An empty Rect2 means "this does not belong in the bar".
func balk_plek(kind: String, maat: Vector2) -> Rect2:
	var b := balk_rect()
	if b.size.x < 1.0 or maat.x < 1.0 or maat.y < 1.0:
		return Rect2()
	var bodem := b.end.y - BALK_LUCHT
	var strook := _strook_mat()
	if staand():
		# The answers always end at the same height, over the thumb; the card is
		# centred in the paper above them, also after its strip went (ticked): it
		# stays where it was.
		var onder := b.end.y - UiThema.PANEEL_VOET
		var px := b.position.x + (b.size.x - maat.x) * 0.5
		if kind == "keuzes" and _inlijn:
			# in the card's sum line, where the answer box was
			var kn := balk_kaart_node()
			if kn != null:
				var km := kn.maat_balk()
				var kr := balk_plek("kaart", km)
				var vak := kn.inlijn_plek(km.x)
				if kr.size.x > 0.0 and vak.size.x > 0.0:
					return Rect2(kr.position + vak.position + (vak.size - maat) * 0.5, maat)
		if kind == "keuzes":
			return Rect2(Vector2(px, onder - maat.y), maat)
		# a card under a picture that runs on over the panel (`BordSpel`) stands at
		# the foot of it, at the thumb: `somkaart(…, {"voet": true})`
		if balk_kaart_voet():
			return Rect2(Vector2(px, onder - maat.y), maat)
		var onder_kaart := maxf(_strook_hoog, _paneel_voet)
		if onder_kaart > 0.0:
			onder -= onder_kaart + _balk_gat()
		return Rect2(Vector2(px, b.position.y + maxf(BALK_LUCHT,
			(onder - b.position.y - maat.y) * 0.5)), maat)
	if _balk_zij > 0.0:
		# The column: the card over its strip, the pair centred in the height
		# of the frame — a phone on its side is held at both ends, and the
		# middle of the right edge is where that thumb rests.
		var gat := _balk_gat() if strook.y > 0.0 else 0.0
		var kaart_hoog := maat.y if kind == "kaart" else _balk_kaart_hoog()
		var stapel := kaart_hoog + gat + strook.y
		var top := b.position.y + maxf(BALK_LUCHT, (b.size.y - stapel) * 0.5)
		var x := b.position.x + (b.size.x - maat.x) * 0.5
		if kind == "keuzes":
			return Rect2(Vector2(x, top + kaart_hoog + gat), maat)
		return Rect2(Vector2(x, top), maat)
	if _naast and strook.y > 0.0:
		# the board beside the card, the pair centred on the paper, each in the
		# middle of the bar's height
		var kaart_breed := maat.x if kind == "kaart" else _balk_kaart_breed()
		var links := b.position.x + (b.size.x - (kaart_breed + NAAST_GAT + strook.x)) * 0.5
		var y := b.position.y + maxf(BALK_LUCHT, (b.size.y - maat.y) * 0.5)
		if kind == "keuzes":
			return Rect2(Vector2(links + kaart_breed + NAAST_GAT, y), maat)
		return Rect2(Vector2(links, y), maat)
	if kind == "keuzes":
		return Rect2(Vector2(b.position.x + (b.size.x - maat.x) * 0.5,
			bodem - maat.y), maat)
	var verhang := (strook.y + BALK_GAT) if strook.y > 0.0 else 0.0
	return Rect2(Vector2(b.position.x + (b.size.x - maat.x) * 0.5,
		bodem - verhang - maat.y), maat)

## The air between the docked card and its strip.  In the side column of the
## shortest phones (a frame under 300 units high: 360 px of screen) every unit
## counts — the check-in's two sentences, a sum and two rows of buttons are 301
## units at the roomy sizes — so there the gap is 4 and the buttons are 48 high
## (`UiThema.balk_maten`), and that card stands in the column instead of
## floating over the guest it asks about.
func _balk_gat() -> float:
	var k := World.kader_rect().size
	if UiThema.balk_vorm(k) == "zij" and k.y < UiThema.BALK_ZIJ_KORT:
		return 4.0
	return BALK_GAT

## The height of the docked card as the bar measured it, for the strip's place
## in the side column.
func _balk_kaart_hoog() -> float:
	var k := balk_kaart_node()
	return 0.0 if k == null else k.maat_balk().y

func _balk_kaart_breed() -> float:
	var k := balk_kaart_node()
	return 0.0 if k == null else k.maat_balk().x

## Decide again which card owns the bar and what it costs the frame.  This
## COMPUTES and caches; it does not tell the world.  `World.meet()` calls it
## between taking the new frame and fitting the room into it, because the fit
## has to know what the bar takes before the scale is taken — asking
## afterwards would mean two `kader_veranderd` per resize, the first one
## carrying a scale that is already wrong.
func balk_bepaal() -> float:
	if staand():
		return _bepaal_staand()
	# The owner is written down FIRST: `balk_nodig()` asks the card and the
	# strip what they measure, and both of them look up `_balk_kaart` to find
	# the strip.  Deciding after measuring would measure nothing.
	var oud := _balk_kaart
	_balk_kaart = balk_kandidaat()
	_zet_inlijn(false)
	var kost := 0.0
	var zij := 0.0
	# a strip that is a board (2026-12-28): where it does not fit the strip is
	# four buttons again, and the card docks as it always did
	var bord := _strook_bord() if _balk_kaart != "" else null
	if _balk_kaart != "" and balk_vorm() == "zij":
		# The side column costs the room WIDTH, never height: it docks when the
		# stack fits the frame's height and the column's width, else the card
		# floats as it always did on such a frame.
		var k := World.kader_rect().size
		var kolom := UiThema.zij_breed(k)
		_zet_naast(0.0)
		if bord != null and not (balk_nodig("min") <= k.y and balk_breed_nodig("min") <= kolom):
			bord.laat_vlak_los()
		if balk_nodig("min") <= k.y and balk_breed_nodig("min") <= kolom:
			zij = kolom
	elif _balk_kaart != "":
		# Both ceilings apply, whichever is lower.  `balk_dak()` is the
		# owner's rule of a third; `balk_ruimte()` is the room's own claim.
		var plafond := minf(balk_dak(), balk_ruimte())
		var bodem := minf(balk_hoog(), plafond)
		var breed := World.kader_rect().size.x - 2.0 * BALK_LUCHT
		var ruimte := 0.0
		var kader := World.kader_rect().size
		if bord != null and _naast_nee.get(bord.get_instance_id(), Vector2.ZERO) != kader:
			ruimte = minf(bord.vlak_wens().x, floorf(breed * NAAST_DEEL)) + NAAST_GAT
		_zet_naast(ruimte)
		if bord != null:
			# beside the card first, then under it, then the buttons
			if _naast and not (balk_nodig("min") <= plafond and balk_breed_nodig("min") <= breed):
				_naast_nee[bord.get_instance_id()] = kader
				_zet_naast(0.0)
			if not _naast and not (balk_nodig("min") <= plafond and balk_breed_nodig("min") <= breed):
				bord.laat_vlak_los()
		var nodig := balk_nodig("min")
		if nodig <= plafond and balk_breed_nodig("min") <= breed:
			kost = clampf(nodig, bodem, plafond)
		else:
			_zet_naast(0.0)
	else:
		_zet_naast(0.0)
	if kost <= 0.0 and zij <= 0.0:
		_balk_kaart = ""
	# The look follows the dock: the card and its strip that own the bar render
	# in bar-mode (big, bare), the one that just lost it goes back to its paper
	# (B4).  The fit was measured in bar-mode either way, so this cannot make
	# the decision wobble.
	_zet_balk_render(oud, false)
	_zet_balk_render(_balk_kaart, true)
	_balk_kost = maxf(0.0, kost)
	_balk_zij = maxf(0.0, zij)
	if _naast_nee.size() > 24:
		_naast_nee.clear()
	if _inlijn_nee.size() > 24:
		_inlijn_nee.clear()
	_vlak_rek()
	return _balk_kost

## Put one card and its answer strip into the bar look (`aan`) or back to the
## floating look.  A no-op when the card is gone.
func _zet_balk_render(id: String, aan: bool) -> void:
	if id == "":
		return
	var s = Hits.spot(id)
	if s != null and is_instance_valid(s.knoop) and s.knoop is UiSomkaart:
		(s.knoop as UiSomkaart).zet_balk_stand(aan)
	var st = Hits.spot(id + "_keuzes")
	if st != null and is_instance_valid(st.knoop) and st.knoop is UiKeuzes:
		(st.knoop as UiKeuzes).zet_balk_stand(aan)

## Recompute what the bar costs and hand the result to the world.  Called on
## the events that can change it — a card opening or closing, a sentence, a
## second sentence, a help line, an answer in the box — and from nowhere
## else.  `World.zet_balk()` returns straight away when the height is the
## same, so an event that changed nothing costs one minimum-size query.
## `_balk_tellingen` is what `test_balk.gd` watches: nothing may tick while
## the screen stands still.
func _balk_herstel() -> void:
	_balk_tellingen += 1
	if _balk_stil > 0:
		return
	_balk_pas()
	# One more settle at the end of the same frame.  A game is allowed to
	# tidy the card it just got — `games/voerkar/spel.gd` hides the som line
	# and the answer box right after `somkaart()` returns — and it owes the
	# bar no call for that.  A notification from inside the emit chain of a
	# pass lands here too and is remembered rather than obeyed, which is what
	# keeps that chain from recursing.
	if not _balk_bezig and not _balk_nameeting:
		_balk_nameeting = true
		call_deferred("_balk_na_meeting")


func _balk_na_meeting() -> void:
	_balk_nameeting = false
	if _balk_stil > 0:
		return
	_balk_pas()


## True while a pass is running, so the `kader_veranderd` chain it starts
## cannot start another one.
var _balk_bezig := false

## True while a deferred settle is already queued for this frame.
var _balk_nameeting := false

## One settle: compute what the bar costs and hand it to the world, and if
## the world's answer changed the very card being measured, settle again —
## four times at most.  `games/was/spel.gd` answers `kader_veranderd` by
## re-weighing its legend, and that calls `Kaart.regel2()`, which notifies
## the bar: without this guard that loop ran until the stack overflowed.
func _balk_pas() -> void:
	if _balk_bezig:
		return
	_balk_bezig = true
	for _pas in 4:
		var oud := _balk_kost
		var oud_zij := _balk_zij
		var kost := balk_bepaal()
		World.zet_balk(kost, _balk_zij)
		if is_equal_approx(_balk_kost, oud) and is_equal_approx(_balk_zij, oud_zij):
			break
	_balk_bezig = false

## The open card with the highest `prio`, newest first among equals.  A card
## that is no longer in `_kaarten` (closed, or never opened through `Ui`) is
## not a candidate and is dropped from the list, so the bar can never be held
## up by a ghost.
func balk_kandidaat() -> String:
	var beste := ""
	var beste_prio := -2147483648
	var weg: Array[String] = []
	for i in range(_balk_volgorde.size() - 1, -1, -1):
		var id: String = _balk_volgorde[i]
		var k = _kaarten.get(id)
		if k == null or not is_instance_valid(k):
			weg.append(id)
			continue
		var s = Hits.spot(id)
		if s == null:
			weg.append(id)
			continue
		if (k as Kaart).geen_balk:
			continue          # this card stays by its own thing (`balk: false`)
		# the panel is always there, so it must never hold (or stay empty for) the
		# card of a room the child is not in
		if staand() and str(s.kamer) != World.kamer_nu():
			continue
		# A lying frame too narrow for the side column (470–590 units wide,
		# under 440 high) had the LOW bar until 2026-12-17, and a card with a
		# second sentence was no candidate for it.  The low bar is gone; such a
		# card still is no candidate there, so it is not measured for a bar it
		# can never stand in and floats exactly as it did (hinkel at 740x360).
		var kd := World.kader_rect().size
		if kd.y < 440.0 and kd.x >= 470.0 and balk_vorm() != "zij":
			var kn := (k as Kaart)._knoop()
			if kn != null and kn.heeft_regel2():
				continue
		var prio := int(s.prio)
		if staand():
			# Only one card is on the glass there, so it has to be the right one: a
			# card of the running game before one of the hotel, an open question
			# before a ticked one, and of equals the newest (this walks back).
			var kaart_af := (s.knoop as UiSomkaart) != null and (s.knoop as UiSomkaart).is_af()
			prio += (10000 if Games.actief() != "" and (k as Kaart).door == Games.actief() else 0) \
				- (1000 if kaart_af else 0)
			if beste == "" or prio > beste_prio:
				beste_prio = prio
				beste = id
			continue
		if prio >= beste_prio:
			beste_prio = prio
			beste = id
	for id in weg:
		_balk_volgorde.erase(id)
	return beste

## Opened through `somkaart`, in opening order; the newest of equal priority
## wins, so `balk_kandidaat()` walks this backwards.
var _balk_volgorde: Array[String] = []

# ------------------------------------------------------------ de som in beeld
#
# Owner, 2026-09-24: "Kan je tijdens een rekensom de hotkeys voor mappen
# verbergen".  While the child answers a sum, the ways OUT of the room step
# aside so the sum is the only thing to do: the room bar's chips (and the
# map chip) fade out and cannot be tapped or focused (`UiKamerbalk.verstop`),
# and the hotel's door signs leave the glass (`Hits.plaats`) — except a door a
# running game has BORROWED (`ctx.hotspots.pak`): that door is the game's
# own tool (the voerkar pushes its trolley through it) and stays.  When the
# sum is answered (ticked) or closed, everything comes back.  Nothing moves:
# the chips keep their place in the shell, so the world frame keeps its size.
#
# The rule, in one place so the bar and the doors can never disagree: a card
# counts while it is open, stands in the room in view, is not ticked yet
# (`klaar()`), and asks a SUM — it asks for a number (`goed`: its strip is
# four numbers) or it carries a sum line (`som`: "2 + 1 =", "3 × 4",
# "€8 − €6 =").  A card with only word choices and no sum line — the
# check-in's room question, a card that only says what happens — asks
# something, but no sum: the room shortcuts stay.  A card in another room
# never counts, so a child who followed a guest out of the receptie is never
# left in a room without doors.

## Is a sum being answered on the glass right now?
func som_in_beeld() -> bool:
	return som_kaart_in_beeld() != ""

## The id of the card that makes it so (the newest), or "" — for the probe.
func som_kaart_in_beeld() -> String:
	var nu := World.kamer_nu()
	for i in range(_balk_volgorde.size() - 1, -1, -1):
		var id: String = _balk_volgorde[i]
		if is_som(id, nu):
			return id
	return ""

## Does card `id` count as a sum in room `kamer` ("" = the room in view)?
func is_som(id: String, kamer := "") -> bool:
	var k = _kaarten.get(id)
	if k == null or not is_instance_valid(k):
		return false
	var s = Hits.spot(id)
	if s == null or not is_instance_valid(s.knoop):
		return false
	if str(s.kamer) != (kamer if kamer != "" else World.kamer_nu()):
		return false
	var kn := s.knoop as UiSomkaart
	if kn == null or kn.is_af():
		return false
	return (k as Kaart).getal_vraag or not kn.som_tekst().strip_edges().is_empty()

# ------------------------------------------------------------------- thema

func _bouw_thema(basis: int, ruim := false) -> void:
	_basis = basis
	_ruim = ruim
	maten = UiThema.maten(basis, ruim)
	thema = UiThema.bouw(basis, ruim)
	var venster := get_window()
	if venster != null:
		venster.theme = thema
	_stempel()

## A Control inherits a theme only from a Control or Window ANCESTOR, and the
## shell's root node is a plain `Node` (architecture.md §5), so the window's
## theme never reaches `Scherm`.  Every top-level Control of the shell is
## therefore stamped by hand — and `tests/test_ui.gd` checks a Label inside the
## real shell, because the tofu this caused was invisible to a headless
## assertion on `Ui.thema` itself.
func registreer_wortels(wortels: Array) -> void:
	_wortels.clear()
	for c in wortels:
		if c is Control:
			_wortels.append(c)
	_stempel()

func _stempel() -> void:
	for c in _wortels:
		if is_instance_valid(c):
			c.theme = thema

## The shell reports the CSS size of the whole screen; `Ui` needs it because the
## tap rule is a rule about fingers, not about frames (art-sound-rules.md §16.5).
func zet_scherm(maat: Vector2) -> void:
	if maat.x < 1.0 or maat.y < 1.0 or maat == _scherm:
		return
	_scherm = maat
	_herzie_maten(World.kader_rect())

## Tests build several shells in one process; this forgets the last one.
func vergeet_scherm() -> void:
	_scherm = Vector2.ZERO

func scherm_maat() -> Vector2:
	return _scherm if _scherm.x > 0.0 else World.kader_rect().size

func _op_kader_veranderd(rect: Rect2, _schaal: Dictionary) -> void:
	_herzie_maten(rect)

## world.md §6.5 / art-sound-rules.md §16.9, evaluated in units on the shell:
##   * the base font drops below a 520 unit FRAME — that is reading size, and
##     the card and the bubbles live in the frame;
##   * a tap target drops to 44 only below a 360 px SCREEN, never at exactly 360
##     (§16.5: `max-width:359px` → 44, `min-width:360px` → 48).  A fingertip
##     does not shrink because the chrome took some room, so this one is
##     measured on the window and not on the world frame.
func _herzie_maten(rect: Rect2) -> void:
	var basis := UiThema.basis_van(rect.size.x)
	var ruim := UiThema.ruim_van(rect.size)
	var kort := scherm_maat()
	var tap := UiThema.tap_van(minf(kort.x, kort.y))
	var anders := basis != _basis or ruim != _ruim or tap != _tap
	if basis != _basis or ruim != _ruim:
		_bouw_thema(basis, ruim)
	_tap = tap
	if anders:
		thema_veranderd.emit()

func basis_maat() -> int:
	return _basis

func tap_maat() -> int:
	return _tap

## True below a 360 unit frame: the card shrinks to ~170 units and every
## sentence wraps (art-sound-rules.md §16.6).
func smal() -> bool:
	return World.kader_rect().size.x < 360.0 or staand()

# ---------------------------------------------------------------- knoppen

## The button factory used by `Hits`.
## `kind` is btn | drop | tag | naam | kaart | keuzes | wolk | bron.
func maak_knop(kind: String, o: Dictionary) -> Control:
	match kind:
		"kaart":
			var k := UiSomkaart.new()
			k.bouw(o, maten, smal())
			return k
		"keuzes":
			var s := UiKeuzes.new()
			s.schrijf = o.get("schrijf", {})
			s.bouw(o.get("keuzes", []), World.kader_rect().size.x, maten,
				str(o.get("titel", "")), o.get("kaart", null), bool(o.get("in_balk", false)))
			return s
		"tag":
			var t := UiGetalTag.new()
			t.bouw(o, maten)
			return t
		"wolk":
			var w := UiWolk.new()
			w.bouw(o, maten, smal())
			return w
		"bron":
			var b := UiBron.new()
			b.bouw(o, maten, _tap)
			return b
		"naam":
			var n := UiNaamplaat.new()
			n.bouw(str(o.get("tekst", o.get("label", ""))), maten)
			return n
		"eigen":
			# A game's own picture that `Hits` places and owns like any other
			# element of that game — the wekker's big clock (2026-09-24).  The
			# game builds it and hands it in as `knoop`; it is never a button,
			# and it goes with the game.  Its size it answers itself
			# (`inhoud_maat()`), like `UiWolk`.
			var eigen = o.get("knoop", null)
			if eigen is Control:
				return eigen
			var leeg := Control.new()
			leeg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			return leeg
	var knop := UiHotKnop.new()
	knop.bouw(o, maten, _tap)
	return knop

# -------------------------------------------------------------- dagwissel

## The turn of the day over the room for a moment (`ui/dagwissel.gd`): a sun
## and "☀️ Dag 4" in the morning, a moon and "🌙 Avond" for the evening round.
## Decoration: nothing while the room is not `World.levendig()` (the test
## runner, reduced motion) or the shell has no toast layer.
func dagwissel(soort: String, woorden: String) -> void:
	if toastlaag == null or not is_instance_valid(toastlaag) or not World.levendig():
		return
	for kind in toastlaag.get_children():
		if kind is UiDagwissel:
			kind.queue_free()
	var d := UiDagwissel.new()
	d.name = "Dagwissel"
	d.bouw(soort, woorden, int(maten.get("wereld", 16)) + 12)
	toastlaag.add_child(d)
	toastlaag.move_child(d, 0)       # under a toast, never over it

# ------------------------------------------------------------------ toast

## A message, never a button (`pointer-events: none` in the HTML).
func toast(tekst: String, soort: String = "") -> void:
	if toastlaag == null:
		print("toast: ", tekst)
		return
	if _toast != null and is_instance_valid(_toast):
		_toast.queue_free()
	var kleur := UiThema.INKT
	var letter := UiThema.WIT
	if soort == "happy":
		kleur = UiThema.MUNT_D
	elif soort == "kind":
		kleur = UiThema.PERZIK_D
	var doos := PanelContainer.new()
	doos.name = "Toast"
	doos.add_theme_stylebox_override("panel",
		UiThema.vulling(UiThema.vlak(kleur, 999, 0), 16, 8))
	doos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lbl := Label.new()
	lbl.text = tekst
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", maten["klein"])
	lbl.add_theme_color_override("font_color", letter)
	doos.add_child(lbl)
	toastlaag.add_child(doos)
	# The toast lives INSIDE the world frame (V1 finding 4): the toast layer
	# covers the whole screen, so a toast at its bottom edge lay over the room
	# bar — "Precies! 🎉" sat on the Zwembad chip and the chip could not be
	# tapped while it faded.  The frame excludes the chrome and the room bar by
	# construction, because it is the band between them.
	var band := toast_band()
	# The Label trap of §4.4 again: an autowrapping Label reports width 1, so a
	# PanelContainer that is sized from its minimum becomes a 33 unit column with
	# one character per line.  The sentence gets the width it needs (capped at
	# 92 % of the band) and the height that width really takes.
	var breed_max := maxf(120.0, band.size.x * 0.92 - 32.0)
	var f := lbl.get_theme_font("font")
	var nodig := breed_max
	if f != null:
		nodig = f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1,
			lbl.get_theme_font_size("font_size")).x
	var breed := clampf(nodig, 24.0, breed_max)
	# `clip_text` takes the Label's own guess (one letter per line) out of the
	# sum; the minimum below is the size it really needs, so nothing is clipped.
	lbl.clip_text = true
	lbl.custom_minimum_size = Vector2(breed, UiThema.wrap_hoogte(lbl, breed))
	var maat := doos.get_combined_minimum_size()
	maat.x = minf(maat.x, band.size.x * 0.92)
	doos.size = maat
	# Under 450 units of height the toast moves to the top of the frame, out of
	# the way of the card and its strip (art-sound-rules.md §16.8).
	var boven := band.size.y < 450.0
	var y := 12.0 if boven else band.size.y - maat.y - 18.0
	# With the maths bar on, the bottom of the frame IS the sum and its answers:
	# "Precies! 🎉" lay over the middle button right when the next question came
	# (2026-09-23).  The toast stands just above the paper, over the room.
	if not boven and balk_aan():
		var papier := balk_rect()
		if papier.size.y > 0.0:
			var boven_papier := papier.position.y - World.kader_rect().position.y
			y = minf(y, boven_papier - maat.y - 10.0)
			# On an upright phone that is where the animal of the turn stands, glad,
			# with his bubble.  After the last answer the foot of the panel is free.
			if staand() and balk_strook_node() == null and not Hits.paneel_bezet():
				y = band.size.y - maat.y - 10.0
				# ... unless the card stands there (a tall game's closing sentence):
				# "Nieuwe sticker!" lay right over it (2026-12-31)
				var kn := balk_kaart_node()
				if balk_kaart_voet() and kn != null:
					y = kn.get_global_rect().position.y - toastlaag.get_global_rect().position.y \
						- band.position.y - maat.y - 8.0
	doos.position = band.position + Vector2(band.size.x * 0.5 - maat.x * 0.5, maxf(12.0, y))
	_toast = doos
	_toast_tijd = TOAST_MS / 1000.0

## The strip a toast may use, in toast-layer coordinates: the world frame, which
## is exactly the band between the chrome and the room bar.  Without a frame
## (headless, before the shell registered) the whole layer is the band.
func toast_band() -> Rect2:
	if knoplaag != null and is_instance_valid(knoplaag) and knoplaag.size.x > 1.0 \
			and toastlaag != null and is_instance_valid(toastlaag):
		var kader := knoplaag.get_global_rect()
		var laag := toastlaag.get_global_rect()
		if kader.size.x > 1.0 and laag.size.x > 1.0:
			return Rect2(kader.position - laag.position, kader.size)
	return Rect2(Vector2.ZERO, toastlaag.size if toastlaag != null else Vector2.ZERO)

func _process(delta: float) -> void:
	# Nothing about the bar is measured here.  It used to be, and that meant a
	# minimum-size query on the docked card in EVERY frame a sum was open —
	# and because `kaart_mat()` also flips the help rule and clears
	# `custom_minimum_size`, every one of those frames re-laid the card out.
	# The bar is event-driven now: `somkaart`, the card's `on_weg`, and the
	# `Kaart` setters that can change its shape each call `_balk_herstel()`.
	# A resize is not missing from that list on purpose — `World.meet()` asks
	# `Ui.balk_bepaal()` itself BEFORE it computes the new frame, and asking
	# again from `kader_veranderd` would feed the frame's own height back into
	# the bar's ceiling (0.34 of a frame the bar just shrank) and let the two
	# chase each other.
	if _toast_tijd > 0.0:
		_toast_tijd -= delta
		if _toast_tijd <= 0.0 and _toast != null and is_instance_valid(_toast):
			_toast.queue_free()
			_toast = null

# ------------------------------------------------------------------ bladen

## A modal sheet.  `o = {titel, hint, inhoud: Array[Control], knoppen, sluitbaar}`.
func blad_open(o: Dictionary) -> UiBlad:
	blad_dicht()
	if bladlaag == null:
		return null
	var b := UiBlad.new()
	b.name = "Blad"
	bladlaag.add_child(b)
	var kader := bladlaag.size
	if kader.x < 1.0 or kader.y < 1.0:
		kader = Vector2(get_window().content_scale_size)
	b.bouw(o, maten, kader)
	_blad = b
	if not bool(o.get("stil", false)):
		Snd.zwiep()           # a sheet slides open; a quiet rebuild does not
	if OS.has_feature("web"):
		_meld_blad(b)
		# and again where they are once a swipe has rolled the sheet
		# (`tools/speel.js` step `rol`, then a tap on a button below the fold)
		var rol := b.get_node_or_null("Midden/Blad/Rol") as ScrollContainer
		if rol != null:
			rol.scroll_ended.connect(func() -> void: _meld_blad(b))
	return b

## Every button on a sheet as `[probe] bladknop <naam>=<rect>` once it has
## popped in, so `tools/speel.js` can tap the prikbord's notes (`Taak0`), a
## sheet's own buttons (`Ksluit`) and whatever else a sheet holds — the board's
## cards were never reported, so a played run could not open a task (speeltest
## 2026-12-17).  Web only; the start sheet's tiles keep their own lines.
func _meld_blad(b: UiBlad) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	if not is_instance_valid(b) or not b.is_inside_tree():
		return
	var stapel: Array = [b]
	while not stapel.is_empty():
		var n: Node = stapel.pop_back()
		for k in n.get_children():
			stapel.append(k)
		if n is Button and (n as Button).is_visible_in_tree():
			print("[probe] bladknop ", n.name, "=", (n as Control).get_global_rect())

func blad_dicht() -> void:
	if _blad != null and is_instance_valid(_blad):
		# the sheet that goes gives up its name at once: it fades out (or is
		# freed at the end of the frame) and the next one must be `Blad` —
		# the shell and the tests find the sheet on screen by that name, and
		# the prikbord that opens behind the start screen would otherwise have
		# left the start screen called `@Blad@2`
		_blad.name = "BladWeg"
		_blad.sluit()
	_blad = null

func blad_open_nu() -> bool:
	return _blad != null and is_instance_valid(_blad)

## The sheet on screen, or null.
func huidig_blad() -> UiBlad:
	return _blad if _blad != null and is_instance_valid(_blad) else null

## Close `b` only if it is still the sheet on screen: the board closing must
## never take the letter sheet with it that opened on top of it.
func blad_dicht_als(b: UiBlad) -> void:
	if b != null and _blad == b:
		blad_dicht()

## The prikbord as a sheet (world.md §3.7, owner 2026-09-23): the cards on a
## piece of cork, each naming its room, instead of bubbles spread round the
## receptie.  `kaarten` are the hotel's cards — or its one `leeg` card —,
## `kies(q)` is what a tapped card does.  `stil`: rebuilt with new content, not
## opened anew, so it does not pop in again.
func prikbord_blad(kaarten: Array, berichten: Array, kies: Callable, stil := false) -> UiBlad:
	if bladlaag == null:
		return null
	var bord := UiPrikbordBlad.new()
	bord.bouw(kaarten, berichten, maten)
	var leeg := kaarten.size() == 1 and bool((kaarten[0] as Dictionary).get("leeg", false))
	var b := blad_open({"titel": UiTekst.PRIKBORD, "hint": "" if leeg else UiTekst.BORD_HINT,
		"inhoud": [bord], "knoppen": [{"id": "sluit", "tekst": UiTekst.SLUITEN}],
		"stil": stil})
	# a card is a tap the rekenwacht counts; while the child owes a sum only a
	# card that leads straight to maths goes (`Reken`), any other one closes
	# the board on the big ➕ button
	bord.taak_gekozen.connect(func(q: Dictionary) -> void:
		if Reken.laat_door("spel", "taak:" + str(q.get("actie", ""))):
			kies.call(q))
	bord.leeg_getikt.connect(func() -> void:
		Reken.laat_door("spel", "blad:leeg")
		blad_dicht())
	return b

# ------------------------------------------------------ wereldprimitieven

## `Ui.wolk(o)` — a speech bubble on an object or an animal (world.md §5.6).
## One line: pictogram · number · sentence.
func wolk(o: Dictionary) -> String:
	var id: String = o.get("id", "wolk%d" % Time.get_ticks_msec())
	var tik: Callable = o.get("tik", Callable())
	# a bubble with its own `tik` DOES something and looks pressable; one
	# without only speaks (UiWolk.actie, owner 2026-09-23)
	var actie := tik.is_valid()
	var getal = o.get("getal", null)
	var zin := ("%s %s %s" % [str(o.get("icoon", "")),
		"" if getal == null else str(getal), str(o.get("tekst", ""))]).strip_edges()
	if not tik.is_valid():
		# Without `tik` a tap reads the text aloud (world.md §5.6, voorlezen
		# 2026-12-17).  Such a bubble lets a finger through (`UiWolk.actie`),
		# so this runs when the bubble is pressed some other way; the
		# rekenwacht counts it as listening, nowhere (`Reken.soort_van`).
		tik = func(_s) -> void: spreek(zin)
	return Hits.maak({
		"id": id, "kind": "wolk", "kamer": o.get("kamer", World.kamer_nu()),
		"x": o.get("x", 0.0), "z": o.get("z", 0.0), "y": o.get("hoog", 20.0),
		# what the bubble belongs to, when it is not simply standing on it: the
		# board's task cards hang on the notice board (V1 finding 5)
		"obj": o.get("obj", ""),
		"icoon": o.get("icoon", ""), "getal": getal,
		"tekst": o.get("tekst", ""), "label": zin,
		"titel": o.get("titel", zin),
		"klas": "hotwolk " + str(o.get("klas", "")), "prio": o.get("prio", 9),
		"door": o.get("door", ""), "volg": o.get("volg", Callable()),
		# `aan`: a bubble that says what lies ON a thing hangs at that thing,
		# like a button (the coins on the meubels counter)
		"op": o.get("op", "auto"),
		# the placing order among bubbles at one depth (the evening's queue)
		"d": o.get("d", NAN),
		"vlak": o.get("vlak", Rect2()), "aan": tik,
		"voortgang": o.get("voortgang", null), "knop": o.get("knop", ""),
		"actie": actie,
		# how many it stands for (the wishes of one kind on an upright phone)
		"badge": o.get("badge", null),
	})

func wolk_weg(id: String) -> void:
	Hits.weg(id)

## `World.getalTag(obj, n, o)` — a bare number ON an object (world.md §5.6).
## `n == null` removes it.  Not clickable, not focusable.
func getal_tag(obj: Variant, n: Variant, o: Dictionary = {}) -> String:
	var id: String = o.get("id", "tag_%s" % str(obj))
	if n == null:
		Hits.weg(id)
		return ""
	var plek := _mik_van(obj, o)
	return Hits.maak({
		"id": id, "kind": "tag", "kamer": o.get("kamer", plek.get("kamer", World.kamer_nu())),
		"x": plek.get("x", 0.0), "z": plek.get("z", 0.0), "y": o.get("y", 8.0),
		"getal": n, "op": "rand", "prio": o.get("prio", 4),
		"titel": o.get("titel", ""), "klas": "hotgetal " + str(o.get("klas", "")),
		"door": o.get("door", ""), "volg": o.get("volg", Callable()),
		"vlak": o.get("vlak", Rect2()),
	})

## `ctx.hotspots.bron(obj, o)` — a drag source with a counter (world.md §5.6).
func bron(obj: Variant, o: Dictionary) -> String:
	var id: String = o.get("id", "bron_%s" % str(obj))
	var plek := _mik_van(obj, o)
	Hits.maak({
		"id": id, "kind": "bron", "kamer": o.get("kamer", plek.get("kamer", World.kamer_nu())),
		"x": plek.get("x", 0.0), "z": plek.get("z", 0.0), "y": o.get("hoog", 12.0),
		"icoon": o.get("icoon", ""), "label": o.get("label", ""),
		"titel": o.get("titel", ""), "aantal": o.get("aantal", 0), "hand": o.get("hand", 0),
		"klas": "hotbron " + str(o.get("klas", "")), "prio": o.get("prio", 6),
		"door": o.get("door", ""), "aan": o.get("tik", Callable()),
		"drop": o.get("drop", ""), "sleep": o.get("sleep", ""), "data": o.get("data", {}),
		"vlak": o.get("vlak", Rect2()), "volg": o.get("volg", Callable()),
		# a source that IS a thing in the room (the purse) hangs at it like a
		# button does (`op: "aan"` with its `obj`)
		"op": o.get("op", "auto"), "obj": o.get("obj", ""),
		# the rekenwacht's marks travel along (VA, 2026-10-09): until then a
		# source dropped them, so the bill's purse (`reken: true`) only counted
		# as maths through its owner and the games' `vrij: true` sources (the
		# tobbe rack, the meubels purse, the key, the laundry pile) were never
		# refused once the budget was out
		"reken": bool(o.get("reken", false)), "vrij": bool(o.get("vrij", false)),
	})
	return id

## The live source Control, so a game can call `zet(aantal, hand)` on it.
func bron_van(id: String) -> UiBron:
	var s := Hits.spot(id)
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop as UiBron

# ------------------------------------------------------- hoe geef je antwoord

## How a number card is answered right now (`hotel/antwoord.gd`, owner
## 2026-12-28): the hotel's own way — "schrijf" (the chalk board, the default),
## "zeg" (speech recognition) or "knop" (four buttons) — unless a test or the
## runner pinned one.  "zeg" without a recogniser (another browser, the desktop)
## is "schrijf": never a dead end.
var _antwoord_proef := ""

func antwoord_wijze() -> String:
	if not _antwoord_proef.is_empty():
		return _antwoord_proef
	var w := Antwoord.van(State.s) if State.s is Dictionary else Antwoord.STANDAARD
	if w == Antwoord.ZEG and not oor_kan():
		return Antwoord.SCHRIJF
	return w

## Can this device listen (`ui/spraak.gd`)?  Asked by name: the game also runs
## where there is no ear at all.
func oor_kan() -> bool:
	var oor = get("spraak")
	return oor != null and oor.has_method("kan") and bool(oor.call("kan"))

## A test's own way of answering ("" = the hotel's again).
func zet_antwoord_proef(wijze: String) -> void:
	_antwoord_proef = wijze if Antwoord.WIJZEN.has(wijze) else ""

## The runner, before every test (`tests/run_tests.gd`): four buttons, as every
## test of before 2026-12-28 expects; `tests/test_antwoord.gd` writes and speaks.
func antwoord_voor_test() -> void:
	_antwoord_proef = Antwoord.KNOP

## The last miss a board read or heard, per card: {getal, goed, tot}.  A game that
## draws its card again after a miss gets a new strip and so a new board; that
## board shows what the old one read for the rest of its time (`bord_mis`).
var _bord_missers := {}

## {getal, rest (s)} while a miss on question `goed` of card `id` still shows.
func bord_mis(id: String, goed: int) -> Dictionary:
	var m: Dictionary = _bord_missers.get(id, {})
	if m.is_empty() or int(m["goed"]) != goed:
		return {}
	var rest := float(m["tot"]) - Time.get_ticks_msec() / 1000.0
	if rest <= 0.05:
		_bord_missers.erase(id)
		return {}
	return {"getal": int(m["getal"]), "rest": rest}

## What the strip of number card `k` needs to be a board instead of buttons
## (`UiKeuzes.schrijf`), {} when this card keeps its buttons: the way, the boxes,
## the answer and what to do with a number that was written or said.
func _schrijf_van(k: Kaart) -> Dictionary:
	var wijze := antwoord_wijze()
	if k != null and wijze != Antwoord.KNOP and not k.eigen_bord.is_empty():
		# a card with its OWN row of numbers that said what the number is
		# (`o.schrijf`, see `somkaart`): the same board, the game's own judge
		var eigen_goed := int(k.eigen_bord.get("goed", -1))
		var kies: Callable = k.eigen_bord.get("kies", Callable())
		var hokjes := Antwoord.hokjes(eigen_goed, k.max_cijfers)
		if eigen_goed < 0 or hokjes > Antwoord.HOKJES_MAX or not kies.is_valid():
			return {}
		return {"wijze": wijze, "hokjes": hokjes, "goed": eigen_goed,
			"kies": _eigen_antwoord(k.id, eigen_goed, kies)}
	if k == null or wijze == Antwoord.KNOP or not k.has_meta("getal_o"):
		return {}
	var goed := int((k.get_meta("getal_o") as Dictionary).get("goed", -1))
	var n := Antwoord.hokjes(goed, k.max_cijfers)
	if goed < 0 or n > Antwoord.HOKJES_MAX:
		return {}
	return {"wijze": wijze, "hokjes": n, "goed": goed, "kies": _getal_antwoord(k.id, goed)}

# ------------------------------------------------------------------ kaart

## `Ui.somkaart(obj, som, o)` — the mini squared-paper card: one mandatory Dutch
## sentence, the sum line, and one strip of choices glued 5 units under it at
## any scale (world.md §5.5).
##
## Every answer is a tap on the strip — there is no keypad and no ✓ (owner,
## 2026-09-14).  A game gives either its own `keuzes` (at most four, pictogram
## AND word) or the right number in `goed`: then the strip carries four numbers
## from `Afleiders.vier` (plus `liever`, the slips the game expects, and `min`),
## the tapped number lands in the answer box and `on_ok(n, kaart)` is called at
## once.  `max` is the digit budget of the box and the ceiling of the numbers.
##
## `o.regel` is mandatory and binding (HOTEL.md §9, architecture.md §1.1 F4):
## one plain sentence with a verb or a question word, pictogram first on that
## same line, <= 8 words AND <= 40 characters.  A violation still draws, and
## logs exactly one warning per card — the same behaviour as the HTML.
func somkaart(obj: Variant, som: String, o: Dictionary) -> Kaart:
	var id: String = o.get("id", "kaart%d" % Time.get_ticks_msec())
	var kaart := Kaart.new()
	kaart.id = id
	kaart.max_cijfers = int(o.get("max", 2))
	kaart.on_ok = o.get("on_ok", Callable())
	kaart.kamer = o.get("kamer", World.kamer_nu())
	kaart.door = o.get("door", "")
	kaart.dier = _dier_van(obj, o)
	kaart.geen_balk = not bool(o.get("balk", true))
	# `reken: true` — a maths question without a number answer or a sum line
	# (the wekker: the child reads the clock and turns the hands), so the room
	# shortcuts wait for it too (`is_som`)
	kaart.getal_vraag = o.has("goed") or bool(o.get("reken", false))
	if o.get("schrijf", null) is Dictionary and not o.has("goed"):
		kaart.eigen_bord = o["schrijf"]
	var keuzes: Array = o.get("keuzes", [])
	var vak := keuzes.is_empty()
	# the question as the dutje knows it: a number card by its id and its right
	# answer, a card with its own choices by its id (`UiDutje.wissel`)
	if keuzes.is_empty() and o.has("goed"):
		kaart.set_meta(SLEUTEL_META, "%s|%d" % [id, int(o["goed"])])
	elif not keuzes.is_empty():
		kaart.set_meta(SLEUTEL_META, id)
		var nieuw: Callable = o.get("dutje_keuzes", Callable())
		if nieuw.is_valid():
			kaart.set_meta("dutje_keuzes", nieuw)
	if keuzes.is_empty() and o.has("goed"):
		keuzes = _getal_keuzes(id, int(o["goed"]), kaart, o)
		# only the plain values the strip is made of: a callable or the card in
		# a meta of the card itself would be a reference cycle, never freed
		var getal_o := {}
		# ... `spreid` too: the strip a nap draws again (`_nieuwe_keuzes`) is
		# spread like the one the card opened with, and like the one a reload draws
		for sleutel in ["goed", "zaad", "min", "max_getal", "liever", "icoon", "spreid"]:
			if o.has(sleutel):
				getal_o[sleutel] = o[sleutel]
		kaart.set_meta("getal_o", getal_o)
	elif keuzes.is_empty() and kaart.on_ok.is_valid():
		push_warning('somkaart "%s" heeft on_ok maar geen goed of keuzes: er valt niets te kiezen' % id)
	if keuzes.size() > MAX_KEUZES:
		push_warning('somkaart "%s" heeft %d keuzes; hooguit %d' % [id, keuzes.size(), MAX_KEUZES])
		keuzes = keuzes.slice(0, MAX_KEUZES)
	var plek: Dictionary = _mik_van(obj, o)
	var spot := {
		"id": id, "kind": "kaart", "kamer": kaart.kamer,
		"vlak": o.get("vlak", _vlak_van(plek, kaart.kamer)),
		"x": plek.get("x", 0.0), "z": plek.get("z", 0.0), "y": o.get("hoog", 22.0),
		"op": "midden", "vast": true, "prio": o.get("prio", 14),
		"paar": bool(o.get("paar", true)),
		"door": kaart.door, "titel": o.get("titel", ""),
		"icoon": o.get("icoon", ""), "regel": o.get("regel", ""),
		"regel2": o.get("regel2", ""), "som": som,
		"max": kaart.max_cijfers, "keuzes": keuzes, "vak": vak,
		"on_weg": func(_s) -> void:
			_kaarten.erase(id)
			# unanswered, its answer time goes with it (the denktijd)
			_denk_kaart_weg(id)
			# The bar lets go of the card the moment it goes, and the world
			# takes back what it gave.  This is the line whose absence made
			# `0ba9e63` fail: a card that closed left the bar grown forever.
			_balk_herstel(),
	}
	if o.has("volg"):
		spot["volg"] = o["volg"]
	# `Hits.maak` first: a spot with the same id is removed and its `on_weg`
	# erases that id — only then may the new card be remembered (I2, hinkel).
	# `_balk_stil` keeps that removal from dropping the bar to zero and back up
	# again inside one call: the world is told once, at the end.
	_balk_stil += 1
	# the same card drawn again keeps the time its question has gathered
	_denk_vervangt = id
	Hits.maak(spot)
	_denk_vervangt = ""
	_kaarten[id] = kaart
	if not _balk_volgorde.has(id):
		_balk_volgorde.append(id)
	_balk_stil -= 1
	_balk_herstel()
	kaart_geopend.emit(id)
	keur_regel(id, o.get("regel", ""))
	if not str(o.get("regel2", "")).is_empty():
		keur_regel(id + " (regel2)", o.get("regel2", ""))
	if not keuzes.is_empty():
		kaart.strook_id = id + "_keuzes"
		var strook := {
			"id": kaart.strook_id, "kind": "keuzes", "kamer": kaart.kamer,
			"x": plek.get("x", 0.0), "z": plek.get("z", 0.0), "y": o.get("hoog", 22.0),
			"vast": true, "prio": 13, "door": kaart.door,
			"kleef_aan": id, "keuzes": keuzes, "kaart": kaart,
			"titel": o.get("keuze_titel", "kies er een"),
		}
		var bewaard := strook.duplicate()
		bewaard.erase("kaart")
		bewaard.erase("keuzes")
		kaart.set_meta(STROOK_META, bewaard)
		# a number card is written or said where the board has room (2026-12-28);
		# after the plain copy above: a callable in a meta of the card is a cycle
		var bord := _schrijf_van(kaart)
		if not bord.is_empty():
			strook["schrijf"] = bord
		_balk_stil += 1
		Hits.maak(strook)
		_balk_stil -= 1
		_balk_herstel()
	# when the strip opened, for the dutje: a miss right after it is a guess;
	# and a maths card that comes up while the animal sleeps sleeps with it
	kaart.set_meta(OPEN_META, dutje.nu())
	kaart.set_meta(KEUZES_META, keuzes.size())
	kaart.set_meta(VOET_META, bool(o.get("voet", false)))
	if dutje.slaapt() and kaart_rekent(kaart):
		_dutje_leg_op(kaart, kaart.dier)
	return kaart

## At most this many buttons on one strip (owner, 2026-09-14).
const MAX_KEUZES := 4

## The four number buttons of a card with `goed`: pictogram and number in one
## button (HOTEL.md §9), the tapped number in the box, `on_ok` straight away.
## The seed is the card, the answer and the day, so a slip brings the same
## strip back and a reload draws the same one.
func _getal_keuzes(id: String, goed: int, kaart: Kaart, o: Dictionary) -> Array:
	var dag: int = int(State.s.get("dag", 1)) if State.s is Dictionary else 1
	var zaad: int = int(o.get("zaad", (hash(id) % 100003) + dag * 17))
	var plafond: int = int(pow(10, kaart.max_cijfers)) - 1
	var opties := {"min": o.get("min", 0), "max": o.get("max_getal", plafond), "liever": o.get("liever", []),
		"spreid": o.get("spreid", false)}
	# After a nap this question put the animal to sleep with (owner, 2026-11-19,
	# "1 na dutje"): the same right answer, three NEW wrong ones — a new seed, not
	# the slips the game names, not a number it showed before.  From the file,
	# so a reload draws this same new strip (`UiDutje.wissel`).
	var sleutel := "%s|%d" % [id, goed]
	var wissel := dutje.wissel(sleutel)
	if wissel > 0:
		zaad += wissel * 7919
		opties["liever"] = []
		opties["mijd"] = dutje.gezien(sleutel)
	var getallen := Afleiders.vier(goed, zaad, opties)
	kaart.set_meta("getallen", getallen)
	# `knop_icoon`: the pictogram ON the answer buttons when it is not the
	# card's own (the bill's sentence is about nights 🛏, its answer is money 💶)
	var icoon := str(o.get("knop_icoon", o.get("icoon", "")))
	var antwoord := _getal_antwoord(id, goed)
	var uit: Array = []
	for g in getallen:
		var n: int = g
		uit.append({"id": "n%d" % n, "icoon": icoon, "tekst": str(n), "kort": str(n),
			"titel": str(n),
			"kies": func(_k, k: Kaart) -> void:
				antwoord.call(n, k)})
	return uit

## What number `n` does as the answer of number card `id` — tapped on the strip,
## written on the board or said (`UiKeuzes`): one path for all three.
func _getal_antwoord(id: String, goed: int) -> Callable:
	var sleutel := "%s|%d" % [id, goed]
	return func(n: int, k: Kaart) -> void:
		if k == null or k.pauze:
			return
		k.zet(str(n))
		k.zet_goed(false)
		if n != goed:
			# The miss is answered here, centrally, so every game that
			# hands out four numbers gets it without knowing about it.
			# `on_ok` still runs right after: the game keeps its own
			# misser count (for the adaptive signal) and its own
			# `Snd.zacht()` (S5 step 3) — and shows no help after a
			# mistake, in any game (owner 2026-09-24).
			_bord_missers[id] = {"getal": n, "goed": goed,
				"tot": Time.get_ticks_msec() / 1000.0 + UiSchrijfvlak.MIS_S}
			misser(k, k.dier)
		else:
			_bord_missers.erase(id)
			# ... and so is the right one, for the rekenwacht: the
			# maths since its last pay-back buys free play back.  A game
			# does not call `ctx.reken_goed()` for a number strip.
			Reken.goed(id)
			# answered: next time this question has its own strip again
			dutje.vergeet(sleutel)
		roep(k.on_ok, [n, k])

## The same for a card with its own row of numbers (`o.schrijf`): the game
## judges the number itself, as it does for one of its buttons — the miss, the
## pay-back and its own count are in ITS handler.  Here only what the board
## needs: what was read stays visible on the board the game draws next.
func _eigen_antwoord(id: String, goed: int, kies: Callable) -> Callable:
	return func(n: int, k: Kaart) -> void:
		if k == null or k.pauze:
			return
		if n != goed:
			_bord_missers[id] = {"getal": n, "goed": goed,
				"tot": Time.get_ticks_msec() / 1000.0 + UiSchrijfvlak.MIS_S}
		else:
			_bord_missers.erase(id)
		kies.call(n, k)

# ------------------------------------------------------------------ de misser

## A wrong answer has to do something a child can see, and it has to cost
## nothing (S5, owner 2026-09-20; R6 in HOTEL.md §1 stays intact) — and it is
## ALL a wrong answer does (owner, 2026-09-24: "Nee geef geen hulp na fouten.
## Kinderen moeten zelf leren rekenen.  Fout antwoord kiezen moet niet beloond
## worden met hulp maar juist een teleurgesteld dier"): no game shows a help
## line, a ghost answer or a helper after it.  Three things happen: the animal
## of the turn sulks — `sip`, ears down, tail low — for `SIP_TIKKEN` ticks, a
## small bubble says `🔄 Nog een keer` beside it, and the answer strip locks
## for `MIS_PAUZE` seconds.  Then the strip opens again, the box is empty,
## and the SAME four choices stand in the SAME order — the seed of the card
## never moved, so this is not a new question wearing an old one.
##
## Public, because the games without a number strip (a drag, a clock, a
## stroke in the pool) call it from their own miss path, mostly through
## `ctx.ui.misser`.  A card with no animal of the turn (the laundry, the
## furniture book, the clock in the hall) hangs the bubble at the card's own
## thing instead, so the miss is still seen.  `kaart == null` is a miss
## without a card — a coin that slides back, a stroke that fell short — and is
## only the animal; `door` then stamps the bubble for its game.
func misser(kaart: Kaart, dier: String, door := "") -> void:
	if kaart == null:
		var los = World.dier(dier)
		if dier.is_empty() or los == null:
			return
		# a stand-in: it carries the pause and the bubble's id, and it has no
		# strip and no box, so the end of the pause touches nothing else
		kaart = Kaart.new()
		kaart.id = MIS_DIER + dier
		kaart.door = door
		kaart.kamer = str(los.kamer)
		kaart.dier = dier
	if kaart.pauze or dutje.slaapt():
		return
	# the dutje (owner, 2026-11-19): every miss makes the animal a little tired,
	# a quick one more; too tired and it falls asleep instead of sulking
	var keer := int(kaart.get_meta(MISSERS_META, 0)) + 1
	kaart.set_meta(MISSERS_META, keer)
	var slaap := dutje.mis(dutje.is_snel(float(kaart.get_meta(OPEN_META, -1.0))), keer,
		int(kaart.get_meta(KEUZES_META, 0)))
	if slaap > 0.0:
		# after the nap this question starts its count again
		kaart.set_meta(MISSERS_META, 0)
		_dutje_begin(kaart, dier, slaap)
		return
	kaart.pauze = true
	var wolk_id := MIS_WOLK + kaart.id
	var moe := dutje.waarschuwt()
	var o := {"id": wolk_id, "door": kaart.door, "kamer": kaart.kamer, "prio": 12,
		"icoon": UiTekst.DUTJE_WAARSCHUW_ICOON if moe else UiTekst.MIS_ICOON,
		"tekst": UiTekst.DUTJE_WAARSCHUW if moe else UiTekst.MIS_ZIN}
	var plek := Hits.spot(kaart.id)
	var wie = World.dier(dier) if not dier.is_empty() else null
	if wie != null and str(wie.kamer) == kaart.kamer:
		World.pose(dier, "sip", SIP_TIKKEN)
		# ... and it says so, with its own soft "aww" in the place of the
		# game's neutral `Snd.zacht()` (owner 2026-09-24, see "het dier zegt het")
		_dier_zegt(dier, false)
		o["volg"] = _volg_dier(dier)
		o["hoog"] = 46.0
		if staand():
			# a game's board often stands right over him there: beside him then, on
			# whichever side is free, never on the board
			o["op"] = "gast"
		wolk(o)
	elif plek != null:
		# nobody's turn in view — no animal, or one asleep in another room: the
		# bubble goes where the card points, at the thing the question is about
		o["x"] = plek.x
		o["z"] = plek.z
		o["hoog"] = plek.y + MIS_BOVEN
		wolk(o)
	var eigen := Hits.spot(wolk_id)
	if eigen != null:
		kaart.set_meta(MIS_WOLK, eigen.knoop)
	_strook_slot(kaart, true)
	# The pause hangs on the card, not on the game: whoever calls this may
	# walk away, and if the card is gone when the timer fires nothing wakes up
	# to answer.
	var boom := get_tree()
	if boom == null:
		_mis_vrij(kaart)
		return
	await boom.create_timer(MIS_PAUZE).timeout
	_mis_vrij(kaart)


## The far end of a miss: the bubble goes, the strip opens, the box is empty.
## A card that was ticked or closed while the timer ran has already cleared
## `pauze` itself, and then nothing here may touch what it wrote — a ✓ that
## erases itself one second later is worse than no bubble at all.
##
## Only what THIS miss put up comes down: a game that rebuilt its card under
## the same id in the meantime owns a new strip, a new box and perhaps a miss
## of its own.  And only a strip's box is emptied: without a strip the box is
## the game's (the coins on the counter, the number on the key).
func _mis_vrij(kaart: Kaart) -> void:
	if kaart == null or not kaart.pauze:
		return
	var wolk_id := MIS_WOLK + kaart.id
	var eigen := Hits.spot(wolk_id)
	if eigen != null and (not kaart.has_meta(MIS_WOLK)
			or eigen.knoop == kaart.get_meta(MIS_WOLK)):
		wolk_weg(wolk_id)
	# a nap that started in the meantime holds the card shut until it wakes
	if kaart.has_meta(DUTJE_META):
		return
	kaart.pauze = false
	if _kaarten.get(kaart.id) != kaart:
		return
	_strook_slot(kaart, false)
	if not kaart.strook_id.is_empty():
		kaart.zet("")
	kaart.set_meta(OPEN_META, dutje.nu())

# ------------------------------------------------------------------ het dutje

## Too much guessing (`UiDutje`): the animal of the turn lies down and sleeps,
## a lullaby plays, every maths card on screen locks — this one first — and
## every maths tap or drop is refused (`Reken._poort`) until it wakes.
func _dutje_begin(kaart: Kaart, dier: String, s: float) -> void:
	_dutje_nr += 1
	print("[probe] dutje aan s=%d kaart=%s" % [int(s), kaart.id])
	# this question comes back with new wrong answers when it wakes (`_dutje_einde`)
	var sleutel := str(kaart.get_meta(SLEUTEL_META, ""))
	if not sleutel.is_empty() and (kaart.has_meta("getal_o") or kaart.has_meta("dutje_keuzes")):
		var fout: Array = []
		var goed := int((kaart.get_meta("getal_o", {}) as Dictionary).get("goed", -999999))
		for g in (kaart.get_meta("getallen", []) as Array):
			if int(g) != goed:
				fout.append(int(g))
		dutje.wissel_op(sleutel, fout)
		kaart.set_meta(WISSEL_META, true)
	Snd.avond()
	_dutje_leg_op(kaart, dier)
	for id in _kaarten.keys():
		var k: Kaart = _kaarten[id]
		if k != kaart and kaart_rekent(k):
			_dutje_leg_op(k, k.dier)
	_dutje_wekker(_dutje_nr)

## One card asleep: shut like a miss holds it, with the 💤 bubble at its animal
## (lying down, eyes shut) or, with no animal in view, at the card's thing.
func _dutje_leg_op(kaart: Kaart, dier: String) -> void:
	if kaart == null or kaart.has_meta(DUTJE_META):
		return
	kaart.set_meta(DUTJE_META, true)
	kaart.pauze = true
	_dutje_kaarten[kaart.id] = kaart
	_strook_slot(kaart, true)
	var o := {"id": DUTJE_WOLK + kaart.id, "door": kaart.door, "kamer": kaart.kamer, "prio": 12,
		"icoon": UiTekst.DUTJE_ICOON, "tekst": UiTekst.DUTJE_LOS}
	var wie = World.dier(dier) if not dier.is_empty() else null
	var plek := Hits.spot(kaart.id)
	if wie != null and str(wie.kamer) == kaart.kamer and not World.slaapt(dier):
		World.pose(dier, "lig", maxi(1, int(ceil(dutje.rest() / World.TIK))))
		o["tekst"] = UiTekst.dutje_zin(str(wie.naam))
		o["volg"] = _volg_dier(dier)
		o["hoog"] = 46.0
		if staand():
			# a game's board often stands right over him there: beside him then, on
			# whichever side is free, never on the board
			o["op"] = "gast"
		wolk(o)
	elif plek != null:
		o["x"] = plek.x
		o["z"] = plek.z
		o["hoog"] = plek.y + MIS_BOVEN
		wolk(o)

## The nap's end, `nr` the nap it belongs to.
func _dutje_wekker(nr: int) -> void:
	var boom := get_tree()
	if boom == null:
		return
	await boom.create_timer(maxf(0.05, dutje.rest())).timeout
	if nr != _dutje_nr:
		return
	if dutje.slaapt():
		# the clock was moved on (a test hook): wait for the rest
		_dutje_wekker(nr)
		return
	_dutje_einde()

## Awake: every card the nap held opens again, empty, as after a miss — the
## same question, the same four choices — and its animal stands up, glad.
func _dutje_einde() -> void:
	print("[probe] dutje uit")
	for id in _dutje_kaarten.keys():
		var k: Kaart = _dutje_kaarten[id]
		wolk_weg(DUTJE_WOLK + str(id))
		if not k.has_meta(DUTJE_META):
			continue
		k.remove_meta(DUTJE_META)
		if _kaarten.get(id) != k:
			continue
		k.pauze = false
		if k.has_meta(WISSEL_META):
			k.remove_meta(WISSEL_META)
			_nieuwe_keuzes(k)
		_strook_slot(k, false)
		if not k.strook_id.is_empty():
			k.zet("")
		k.set_meta(OPEN_META, dutje.nu())
		var d = World.dier(k.dier) if not k.dier.is_empty() else null
		if d != null and str(d.pose) == "lig" and str(d.staat) == "pose":
			World.pose(k.dier, "blijA", 8)
		_dier_zegt(k.dier, true)
	_dutje_kaarten.clear()

## The question that put the animal to sleep, after the nap: the same card and
## the same right answer, a strip with three new wrong ones — drawn again by
## `_getal_keuzes` (the dutje's file now holds the nap and what was shown), or
## by the game's own `dutje_keuzes(wissel)` for a card with its own choices.
func _nieuwe_keuzes(k: Kaart) -> void:
	var strook: Dictionary = k.get_meta(STROOK_META, {})
	if strook.is_empty() or k.strook_id.is_empty():
		return
	var keuzes: Array = []
	if k.has_meta("getal_o"):
		var o: Dictionary = k.get_meta("getal_o")
		keuzes = _getal_keuzes(k.id, int(o["goed"]), k, o)
	elif k.has_meta("dutje_keuzes"):
		var maak: Callable = k.get_meta("dutje_keuzes")
		if maak.is_valid():
			keuzes = maak.call(dutje.wissel(str(k.get_meta(SLEUTEL_META, k.id))))
	if keuzes.is_empty():
		return
	strook = strook.duplicate()
	strook["keuzes"] = keuzes.slice(0, MAX_KEUZES)
	strook["kaart"] = k
	var bord := _schrijf_van(k)
	if not bord.is_empty():
		strook["schrijf"] = bord
	_balk_stil += 1
	Hits.maak(strook)
	_balk_stil -= 1
	_balk_herstel()
	print("[probe] dutje nieuwe keuzes kaart=%s" % k.id)

## A card with its own choices (`dutje_keuzes`): how many naps its question has
## caused — the game seeds its wrong choices with it when it builds the card
## (after a reload too), so the strip after a nap stays the same strip.
func dutje_wissel(kaart_id: String) -> int:
	return dutje.wissel(kaart_id)

## The runner, before every test (`tests/run_tests.gd`): no nap, an empty meter
## and the dutje OFF (`UiDutje.voor_test`); its own tests switch it on.
func dutje_voor_test() -> void:
	_dutje_nr += 1
	for id in _dutje_kaarten.keys():
		wolk_weg(DUTJE_WOLK + str(id))
	_dutje_kaarten.clear()
	dutje.voor_test()
	# ... and no answer time of an earlier test counts in this one
	_denk_wis()

# -------------------------------------------------------------- de denktijd

## The adaptive signal measures thinking, not the length of a turn (ANALYSIS.md
## §4c, world.md §3.9): a voerkar turn with its cart rides took far over 7 s, so
## band 5 was out of reach in a long game.
##
## Per CARD (review kern F2/F3, 2026-12-13): every tap on its maths strip
## (`kaart_rekent`) is timed from the moment the strip opened (`OPEN_META`, the
## dutje's clock — it opens again after a miss pause and after a nap, so neither
## counts) or from this card's previous timed tap, whichever is later, and the
## taps ADD UP until the right answer (`denk_goed`, called by `Reken.goed` once
## per tap).  So a miss only ever makes a card slower, never faster — the old
## mean over taps let three quick guesses look like quick thinking.  The card's
## time then counts once for the turn; a card that goes without a right answer
## (⬅ Terug, walking away) takes its time with it: nothing of it counts later.
##
## A turn is the running game and `Games.beurt()`.  Outside a game every sum is
## its own turn, the very tap that answered it (`Reken.nr()`): the hotel calls
## `tel` on that tap, and a time it did not take then never counts in a later
## sum.  `State.tel` takes the mean over the turn's cards (`denktijd_neem`) and
## falls back to its own `ms` without one.
const DENK_META := "denk_s"        ## on a card: when its last answer tap was timed
const DENK_MAX_MS := 20000         ## one card counts at most this long (the signal's clamp)
var _denk_open := {}               ## card id -> {ms, beurt}: its taps so far, not yet right
var _denk_laatst := {}             ## the last timed tap: {id, ms (the card's total), nr}
var _denk_vervangt := ""           ## the card `somkaart` is replacing right now (keeps its time)
var _denk_ms := 0                  ## summed card times of this turn, ms
var _denk_n := 0                   ## ... and how many cards
var _denk_beurt := ""              ## the turn they belong to (`_denk_sleutel`)

func _denk_sleutel() -> String:
	var spel := Games.actief()
	if spel.is_empty():
		return "#tik%d" % Reken.nr()
	return "%s#%d" % [spel, Games.beurt()]

## One answer tap on the strip of card `k` (from `roep`, before the answer runs).
func _denk_meet(k: Kaart) -> void:
	if k == null or k.pauze or not kaart_rekent(k):
		return
	var open := float(k.get_meta(OPEN_META, -1.0))
	if open < 0.0:
		return
	var nu := dutje.nu()
	var van := maxf(open, float(k.get_meta(DENK_META, -1.0)))
	k.set_meta(DENK_META, nu)
	# a card left open from an earlier game start starts again at zero
	var beurt := "%s#%d" % [Games.actief(), Games.beurt()]
	var p: Dictionary = _denk_open.get(k.id, {})
	if str(p.get("beurt", "")) != beurt:
		p = {"ms": 0, "beurt": beurt}
	p["ms"] = int(p["ms"]) + clampi(int(round((nu - van) * 1000.0)), 0, DENK_MAX_MS)
	_denk_open[k.id] = p
	_denk_laatst = {"id": k.id, "ms": int(p["ms"]), "nr": Reken.nr()}

## A right answer (`Reken.goed`, once per tap): the card of the last timed tap
## is answered — its summed time counts for the turn.  Only when that tap IS
## this interaction: a right drop or coin after a wrong strip tap does not
## answer the strip.
func denk_goed() -> void:
	if _denk_laatst.is_empty():
		return
	if int(_denk_laatst["nr"]) != Reken.nr():
		_denk_laatst = {}
		return
	_denk_tel_op()

func _denk_tel_op() -> void:
	var sleutel := _denk_sleutel()
	if sleutel != _denk_beurt:
		# another turn began since the last card: its times do not count here
		_denk_beurt = sleutel
		_denk_ms = 0
		_denk_n = 0
	_denk_ms += mini(int(_denk_laatst["ms"]), DENK_MAX_MS)
	_denk_n += 1
	_denk_open.erase(str(_denk_laatst["id"]))
	_denk_laatst = {}

## A card went (`somkaart`'s `on_weg`): unanswered, its time goes with it.  Not
## when `somkaart` rebuilds the same card (the same question, drawn again).
func _denk_kaart_weg(id: String) -> void:
	if id != _denk_vervangt:
		_denk_open.erase(id)

## The mean card time in ms of this turn, or -1 when no card of this turn was
## answered.  It empties the sum: the next turn starts at zero.  A game that
## calls `tel` on the answering tap before it says "right" (`reken_goed`) still
## gets that card: the tap of this very interaction counts first.
func denktijd_neem() -> int:
	if not _denk_laatst.is_empty() and int(_denk_laatst["nr"]) == Reken.nr():
		_denk_tel_op()
	var uit := -1
	if _denk_n > 0 and _denk_beurt == _denk_sleutel():
		uit = int(round(float(_denk_ms) / float(_denk_n)))
	_denk_ms = 0
	_denk_n = 0
	_denk_beurt = ""
	return uit

## How many answered cards this turn has timed so far (tests, probes).
func denktijd_aantal() -> int:
	return _denk_n if _denk_beurt == _denk_sleutel() else 0

## The time card `id` has gathered so far without a right answer, in ms; -1
## when it has none (tests, probes).
func denktijd_open(id: String) -> int:
	return int((_denk_open.get(id, {}) as Dictionary).get("ms", -1))

## Everything forgotten (the runner, before every test).
func _denk_wis() -> void:
	_denk_open.clear()
	_denk_laatst = {}
	_denk_vervangt = ""
	_denk_ms = 0
	_denk_n = 0
	_denk_beurt = ""


func _strook_slot(kaart: Kaart, aan: bool) -> void:
	if kaart == null or kaart.strook_id.is_empty():
		return
	var s := Hits.spot(kaart.strook_id)
	if s == null or not is_instance_valid(s.knoop):
		return
	var strook := s.knoop as UiKeuzes
	if strook != null:
		strook.slot(aan)


## Follow an animal the way the name plate follows its guest.
func _volg_dier(id: String) -> Callable:
	return func() -> Dictionary:
		var d = World.dier(id)
		if d == null:
			return {}
		return {"x": d.x, "z": d.z, "kamer": d.kamer, "vlak": World.vlak_van_dier(id),
			"dier": id}


## Whose turn this is (S5).  A game says so with `o["dier"]`; left out, the
## object the card hangs on is the animal itself when there is one.  An empty
## string means there is no animal, and then a miss is only the pause.
func _dier_van(obj: Variant, o: Dictionary) -> String:
	var gezegd := str(o.get("dier", ""))
	if not gezegd.is_empty():
		return gezegd
	var s := str(obj)
	return s if World.dier(s) != null else ""

# ------------------------------------------------------ het dier zegt het

## Every guest kind has a sad and a happy little voice (`Snd.dier_sip` /
## `Snd.dier_blij`, owner 2026-09-24).  The sad one sounds in `misser`, with
## the `sip` pose.  The happy one needs no hook in any game: a right answer is
## `Snd.ja()` everywhere ("dat klopt!" — every game, and the desk), so when a
## `ja` starts, the animal of the turn answers it `Snd.BLIJ_NA` seconds later:
## after the two notes, never on top of them.  Only an animal the child can
## see makes a sound; one in another room, or asleep, stays quiet.
func _op_geluid(naam: String) -> void:
	if naam == "ja":
		_dier_zegt(dier_van_de_beurt(), true)

## Whose turn it is: the running game's own animal (`Games.speler()`, the one
## on the game bar), or with no game running the animal of the newest open
## card that names one (the check-in at the desk).  "" when there is none.
func dier_van_de_beurt() -> String:
	if not Games.actief().is_empty():
		return Games.speler()
	var ids := _kaarten.keys()
	for i in range(ids.size() - 1, -1, -1):
		var k = _kaarten[ids[i]]
		if k != null and not str(k.dier).is_empty():
			return str(k.dier)
	return ""

func _dier_zegt(dier: String, blij: bool) -> void:
	var d = World.dier(dier) if not dier.is_empty() else null
	if d == null or str(d.kamer) != World.kamer_nu() or World.slaapt(dier):
		return
	if blij:
		Snd.dier_blij(str(d.kind), Snd.BLIJ_NA)
		World.juich(dier)
	else:
		Snd.dier_sip(str(d.kind))

## The mandatory sentence, checked.  Returns true when it fits the budget.
func keur_regel(id: String, zin: String) -> bool:
	if zin.strip_edges().is_empty():
		push_warning('somkaart "%s" heeft geen regel' % id)
		return false
	var woorden := zin.split(" ", false).size()
	if woorden > 8 or zin.length() > 40:
		push_warning('somkaart "%s" heeft een regel van %d woorden en %d tekens; hooguit 8 woorden en 40 tekens'
			% [id, woorden, zin.length()])
		return false
	return true

## A task card on the prikbord keeps its own short line: <= 6 words (HOTEL.md §9).
func keur_taak(id: String, tekst: String) -> bool:
	var woorden := tekst.split(" ", false).size()
	if woorden > 6:
		push_warning('taakkaart "%s" heeft %d woorden; hooguit 6' % [id, woorden])
		return false
	return true

## The screen rectangle of the object a card hangs on, when the object is a
## real thing with a plate.  `Hits` uses it to keep the card OFF it: the sum
## hangs above the bowl, the guest stays whole (HOTEL.md §9).
func _vlak_van(plek: Dictionary, kamer: String) -> Rect2:
	var model := str(plek.get("model", plek.get("n", "")))
	if model.is_empty() or kamer != World.kamer_nu():
		return Rect2()
	return World.vlak_van(model, float(plek.get("x", 0.0)), float(plek.get("z", 0.0)),
		float(plek.get("hoog", plek.get("y", 0.0))), plek.get("params", {}))

## Where a card, a bubble or a tag hangs.  `World.mik` knows the whole search
## order (loose decor, slots, fixed decor); a raw {x, z} always wins.
func _mik_van(obj: Variant, o: Dictionary) -> Dictionary:
	var stuk := World.mik(obj, o.get("kamer", World.kamer_nu()))
	if not stuk.is_empty():
		return stuk
	return {"x": o.get("x", 0.0), "z": o.get("z", 0.0)}

## The handle a game holds on to (architecture.md §6.3).
class Kaart extends RefCounted:
	var id: String
	var strook_id := ""
	var kamer := ""
	var door := ""
	var max_cijfers := 2
	var on_ok: Callable
	var dier := ""                ## the animal of this turn, "" when there is none (S5)
	var pauze := false            ## true while a miss holds the strip shut (S5)
	## `somkaart(..., {balk: false})`: never docked in the maths bar.  For a
	## game whose whole layout hangs on one wall and must not jump when the
	## world shrinks for the bar between two steps (the key board, 2026-09-23).
	var geen_balk := false
	## `somkaart(..., {goed: n})`: the card asks for a number, so it is a sum
	## even without a sum line (`Ui.is_som`, owner 2026-09-24).
	var getal_vraag := false
	## `somkaart(..., {keuzes: [...], schrijf: {goed: n, kies: func(n, kaart)}})`
	## (2026-12-28): a card with its OWN four numbers whose answer is a number
	## can be written or said too, where the board has room — `kies` is the game's
	## own judge, for ANY number.  {} = this card is always buttons.
	var eigen_bord := {}
	var _getikt := ""            ## what the child chose, never what a game wrote

	func _knoop() -> UiSomkaart:
		var s = Hits.spot(id)
		if s == null or not is_instance_valid(s.knoop):
			return null
		return s.knoop as UiSomkaart

	func regel(zin: String) -> void:
		var k := _knoop()
		if k != null and k.regel_label != null:
			k.zet_regel(zin)
			Ui.keur_regel(id, zin)
			# a different sentence wraps to a different number of lines
			Ui._balk_herstel()

	func regel2(zin: String) -> void:
		var k := _knoop()
		if k != null:
			k.zet_regel2(zin)
			if not zin.is_empty():
				Ui.keur_regel(id + " (regel2)", zin)
			# a whole second line appears or disappears
			Ui._balk_herstel()

	func som(tekst: String) -> void:
		var k := _knoop()
		if k != null:
			k.zet_som(tekst)
			Ui._balk_herstel()

	func zet(tekst: String) -> void:
		_getikt = tekst
		var k := _knoop()
		if k != null and k.vak_label != null:
			k.zet_vak(tekst)
			Ui._balk_herstel()

	func hulp(tekst: String) -> void:
		var k := _knoop()
		if k == null or k.hulp_label == null:
			return
		# The help line is the one thing that changes the height of a card
		# after it opened, so it is the one thing the bar of §3.1 has to
		# follow.  It never reads this label's own minimum: an autowrap
		# Label reports the height at whatever width it last had, and a
		# card whose help line arrived before its first frame answers 631
		# units for "Tel de ballen: 3 en nog 2".  `Ui.kaart_mat()` asks
		# the theme instead, at the width the card is really drawn at.
		k.zet_hulp(tekst)
		Ui._balk_herstel()

	func getal() -> Variant:
		if _getikt.is_empty() or not _getikt.is_valid_int():
			return null
		return _getikt.to_int()

	func zet_goed(goed: bool) -> void:
		var k := _knoop()
		if k != null:
			k.zet_goed(goed)

	## Tick the card: the strip goes, the card stays readable.
	func klaar() -> void:
		_mis_af()
		# answered: a question that once put the animal to sleep has its own
		# strip again next time (`UiDutje.vergeet`)
		Ui.dutje.vergeet(str(get_meta(Ui.SLEUTEL_META, id)))
		if strook_id != "":
			Hits.weg(strook_id)
			strook_id = ""
		var k := _knoop()
		if k != null:
			k.zet_goed(true)
			k.zet_af()
		zet("✓")
		# the strip that set the bar's width is gone
		Ui._balk_herstel()

	func weg() -> void:
		_mis_af()
		if strook_id != "":
			Hits.weg(strook_id)
			strook_id = ""
		Hits.weg(id)

	## A card that ends in the middle of a miss ends the miss with it (S5
	## step 6).  The timer is still running and will still fire; clearing
	## `pauze` here is what tells it that there is nothing left to unlock,
	## so it never clears a ✓ that the game wrote in the meantime.
	func _mis_af() -> void:
		pauze = false
		Ui.wolk_weg(Ui.MIS_WOLK + id)

func kaart_van(id: String) -> Kaart:
	return _kaarten.get(id)

## Is a tap on this card's strip maths (the rekenwacht)?  The same rule as
## `is_som` without the room: the card asks a number (`goed`), says it is a
## maths question (`reken: true`), or carries a sum line ("3 × 7",
## "€8 − €6 =").  A card with only word choices and no sum line — the
## check-in's room question, the paskamer's outfit — is not.
func kaart_rekent(k) -> bool:
	if k == null or not (k is Kaart):
		return false
	var kaart := k as Kaart
	if kaart.getal_vraag:
		return true
	var kn := kaart._knoop()
	return kn != null and not kn.som_tekst().strip_edges().is_empty()

# -------------------------------------------------------------- naamplaten

## The name plate above a guest (world.md §2.10).  `World` owns the point.
##
## The plate is a hotspot of kind `naam`: it lives in `Naamlaag` (under the
## buttons, never clickable) but it takes part in the band grid's RESERVATION
## like a number tag, so a button can no longer land under it — that is what put
## "Boef" over the Prikbord button (I1 finding 3).  It follows its guest by the
## guest's own plate rectangle, so it hangs against the head at any scale.
func naamplaat(id: String, naam: String, punt: Vector2 = Vector2.ZERO) -> void:
	if naamlaag == null:
		return
	if _plaat_teken.has(id):
		naam = "%s %s" % [_plaat_teken[id], naam]
	var spot_id := PLAAT + id
	var s := Hits.spot(spot_id)
	if s != null and is_instance_valid(s.knoop):
		var p := s.knoop as UiNaamplaat
		if p != null and p.text != naam:
			p.text = naam
			p.update_minimum_size()
		return
	var d = World.dier(id)
	Hits.maak({
		"id": spot_id, "kind": "naam", "door": PLAAT, "prio": 3,
		"kamer": d.kamer if d != null else World.kamer_nu(),
		"x": d.x if d != null else punt.x, "z": d.z if d != null else 0.0, "y": 0.0,
		"tekst": naam, "volg": _volg_plaat(id),
	})
	_naamplaten[id] = spot_id

## Where the plate hangs: on its guest, with the guest's own drawn rectangle so
## the band grid knows exactly what to keep clear.
func _volg_plaat(id: String) -> Callable:
	return func() -> Dictionary:
		var d = World.dier(id)
		if d == null:
			return {}
		return {"x": d.x, "z": d.z, "kamer": d.kamer, "vlak": World.vlak_van_dier(id),
			"dier": id}

## A sign in front of a guest's name — "👀" while the camera walks along with
## him (`Hotel.volg`) — or `""` to take it off again.  The room redraws its
## plates every frame, so the sign is kept here and not in the plate.
var _plaat_teken: Dictionary = {}

func zet_plaat_teken(id: String, teken: String) -> void:
	if teken.is_empty():
		_plaat_teken.erase(id)
	else:
		_plaat_teken[id] = teken

func plaat_teken(id: String) -> String:
	return str(_plaat_teken.get(id, ""))

func naamplaat_weg(id: String) -> void:
	Hits.weg(PLAAT + id)
	_naamplaten.erase(id)

func naamplaten_leeg() -> void:
	for id in _naamplaten.keys():
		Hits.weg(PLAAT + id)
	_naamplaten.clear()

## The live plate Control of a guest, for the tests.
func naamplaat_van(id: String) -> UiNaamplaat:
	var s := Hits.spot(PLAAT + id)
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop as UiNaamplaat

# -------------------------------------------------------------- taalhulpjes

## `meervoud(n, een, veel)` — always used; a wrong plural makes a six-year-old
## read the sentence twice.
func meervoud(n: int, een: String, veel: String) -> String:
	return "%d %s" % [n, een if n == 1 else veel]

const WOORDEN := ["nul", "een", "twee", "drie", "vier", "vijf", "zes", "zeven",
	"acht", "negen", "tien", "elf", "twaalf", "dertien", "veertien", "vijftien",
	"zestien", "zeventien", "achttien", "negentien", "twintig"]

func woord(n: int) -> String:
	return WOORDEN[n] if n >= 0 and n < WOORDEN.size() else str(n)

## Read a short prompt aloud (HOTEL.md §9: never compulsory, never automatic —
## only after a tap).  `ui/voorlezen.gd` (2026-12-17): Godot's own text to
## speech with a Dutch voice, the sentence as a person reads it
## (`UiTekst.spreektekst`); nothing without a Dutch voice, with the sound off
## or with the parent's switch off.
func spreek(zin: String) -> void:
	voorlezen.spreek(zin)

## What was asked to be read aloud lately (tests, probes).
func gesproken() -> Array[String]:
	return voorlezen.gesproken()

## Run `fn`; every sentence it asked to be read aloud, in order.
func luister_spraak(fn: Callable) -> Array[String]:
	return voorlezen.luister(fn)

## The runner, before every test (`tests/run_tests.gd`): no voice, nothing said.
func voorlezen_voor_test() -> void:
	voorlezen.voor_test()

## The runner, before every test: no (pretended) ear, nobody listening.
func spraak_voor_test() -> void:
	spraak.voor_test()

## A voice came, or the sound or the parent's switch changed: every open card
## shows or hides its speaker, and the bar measures again.
func _ververs_sprekers() -> void:
	var anders := false
	for id in _kaarten.keys():
		var s = Hits.spot(id)
		if s != null and is_instance_valid(s.knoop) and s.knoop is UiSomkaart:
			anders = (s.knoop as UiSomkaart).ververs_spreker() or anders
	if anders:
		_trap_kaart = 0           # the panel of an upright phone chooses its rung again
		_balk_herstel()
		World.vuil()

## Reduced motion.  Godot exposes no `prefers-reduced-motion`, so this owns it.
func rust_modus() -> bool:
	return _rust

func zet_rust_modus(aan: bool) -> void:
	_rust = aan

## `Ui.opKader(fn)` — subscribe to frame changes; returns the unsubscribe.
## Always unsubscribe in stop().
func op_kader(fn: Callable) -> Callable:
	World.kader_veranderd.connect(fn)
	return func() -> void:
		if World.kader_veranderd.is_connected(fn):
			World.kader_veranderd.disconnect(fn)

## Call a game's callback with as many arguments as it declared.  The specs
## document `kies(k, kaart)` and `on_ok(n, kaart)`, while the reference game in
## `res://games/_voorbeeld/` declares one parameter; GDScript refuses a call
## with too many, so the arity is honoured instead of being assumed.
func roep(cb: Callable, args: Array) -> Variant:
	if not cb.is_valid():
		return null
	# a tap on an answer strip (`UiKeuzes` calls `kies` with [keuze id, card]):
	# time it for the adaptive signal before the answer does anything
	if args.size() == 2 and args[0] is String and args[1] is Kaart:
		_denk_meet(args[1])
	var n := cb.get_argument_count()
	if n >= args.size():
		return cb.callv(args)
	return cb.callv(args.slice(0, n))

# ---------------------------------------------------------- tekencontrole

## Does the bundled font subset carry this character?  `Font.has_char()` walks
## the fallbacks, so one call covers Nunito, the symbol subset and the colour
## emoji subset (architecture.md §7.5).
func heeft_teken(teken: int) -> bool:
	if thema == null or thema.default_font == null:
		return true
	if teken < 32 or teken == 0xFE0F:
		return true          # control characters and the variation selector
	return thema.default_font.has_char(teken)

## Every character of a child-facing string that the subset does not carry.
func mist_tekens(zin: String) -> Array[String]:
	var uit: Array[String] = []
	for i in zin.length():
		var c := zin.unicode_at(i)
		if not heeft_teken(c) and not uit.has(char(c)):
			uit.append(char(c))
	return uit
