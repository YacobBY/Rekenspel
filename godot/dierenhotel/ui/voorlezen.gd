class_name UiVoorlezen
extends Node
## Voorlezen (2026-12-17): the hotel reads a question aloud in Dutch when the
## child taps it.  Rule 4 of the design contract says "no reading required",
## yet every sum card carries one Dutch sentence and a child of six cannot
## always read it (`docs/onderzoek/2026-10-08-4-kind-ux-art-geluid.md` §2,
## "Voorlezen", and its advice 9).
##
## The voice is Godot's own text to speech (`DisplayServer.tts_*`; the project
## setting `audio/general/text_to_speech` is on).  On the web export Godot hands
## it to the browser's `speechSynthesis`, whose list of voices arrives late —
## it can be empty for the first seconds — so an empty answer is asked again
## (`ZOEK_S`, `ZOEK_MAX` times, and once more on every `spreek()`), never taken
## for "no voice".  Of the Dutch voices an `nl-NL` one beats an `nl-BE` one and
## a voice on the device beats one on a server (the web's `localService`).
## There is NO Dutch voice: the feature is simply absent — no pictogram, no
## switch on the start sheet, nothing breaks, and no English voice ever reads
## a Dutch sentence.
##
## Never automatic: only after a tap (a browser speaks only inside a user
## gesture, and a hotel that talks by itself is tiring).  A new sentence stops
## the one still being spoken.  With the game's sound off (`Snd.dempt()`) or
## the parent's switch off (`aan`, the start sheet's `🔊 Voorlezen`) nothing is
## spoken and no card shows the pictogram.  The switch lives in its own small
## file (`PAD`), outside the three hotels, like the dutje's and the
## rekenwacht's.
##
## Listening is neither maths nor play: the rekenwacht counts it nowhere and
## never refuses it (`Reken.LUISTER`, `docs/REKENWACHT.md`).

## A voice was found, or the switch or the sound changed: an open card shows or
## hides its speaker (`Ui._ververs_sprekers`).
signal veranderd()
## Something was asked to be read aloud, as it would be said.
signal gesproken_tekst(tekst: String)

const PAD := "user://dierenhotel-voorlezen.json"
const VERSIE := 1
const TEMPO := 0.9          ## a little slower than normal
const TOON := 1.0
const VOLUME := 100         ## the web's utterance volume is this / 100
const ZOEK_S := 1.0         ## ask for the voices again this often ...
const ZOEK_MAX := 90        ## ... this many times (the web's list comes late)
const GESPROKEN_MAX := 32

## The parent's switch (start sheet), default on.
var aan := true
var _stem := ""             ## the voice id Godot speaks with; "" = no Dutch voice
var _stem_naam := ""
var _stem_taal := ""
var _nep := false           ## a test pretends a voice (`doe_alsof`): the engine is never called
var _nep_bezig := false     ## ... and this is "still speaking"
var _gesproken: Array[String] = []
var _gestopt := 0           ## how often a new sentence cut an old one short
var _nr := 0                ## utterance ids
var _pogingen := 0
var _klok: Timer = null
var _was_stil := false      ## `Snd.dempt()` as last seen

func _ready() -> void:
	name = "Voorlezen"
	lees()
	_was_stil = Snd.dempt()
	if not _kan_tts():
		return
	_zoek()
	if _stem.is_empty():
		_klok = Timer.new()
		_klok.wait_time = ZOEK_S
		_klok.timeout.connect(_nog_eens)
		add_child(_klok)
		_klok.start()

## The game's sound toggle (`Snd.schakel`) has no signal of its own: the
## pictograms follow it from here.
func _process(_dt: float) -> void:
	var gedempt := Snd.dempt()
	if gedempt != _was_stil:
		_was_stil = gedempt
		if gedempt:
			stil()        # the sound goes off: so does a sentence still being said
		veranderd.emit()

# ------------------------------------------------------------------ de stem

## Is there a Dutch voice?  (The start sheet shows its switch only then.)
func heeft_stem() -> bool:
	return not _stem.is_empty()

## May a card show its speaker and read itself aloud right now?
func kan() -> bool:
	return aan and heeft_stem() and not Snd.dempt()

func stem_naam() -> String:
	return _stem_naam if heeft_stem() else "geen"

func _kan_tts() -> bool:
	return DisplayServer.get_name() != "headless" \
		and bool(ProjectSettings.get_setting("audio/general/text_to_speech", false))

func _nog_eens() -> void:
	_pogingen += 1
	_zoek()
	if (heeft_stem() or _pogingen >= ZOEK_MAX) and _klok != null:
		_klok.stop()

## Ask the engine for its voices and keep the best Dutch one.
func _zoek() -> void:
	if _nep or not _kan_tts() or heeft_stem():
		return
	var nl: Array[Dictionary] = []
	for v in DisplayServer.tts_get_voices():
		var d: Dictionary = v
		if str(d.get("language", "")).to_lower().begins_with("nl"):
			nl.append(d)
	if nl.is_empty():
		return
	var op_server := _web_serverstemmen()
	var beste := {}
	var punten := -1
	for d in nl:
		var taal := str(d.get("language", "")).to_lower().replace("-", "_")
		var p := (2 if taal.begins_with("nl_nl") else 0) \
			+ (0 if op_server.has(str(d.get("name", ""))) else 1)
		if p > punten:
			punten = p
			beste = d
	if beste.is_empty():
		return
	_stem = str(beste.get("id", ""))
	_stem_naam = str(beste.get("name", _stem))
	_stem_taal = str(beste.get("language", ""))
	print("[probe] stem naam=%s taal=%s" % [_stem_naam, _stem_taal])
	veranderd.emit()

## The names of the browser's voices that run on a server (`localService`
## false), which Godot's own list does not tell.  Empty off the web.
func _web_serverstemmen() -> Array:
	if not OS.has_feature("web"):
		return []
	var uit = JavaScriptBridge.eval("(function(){try{return JSON.stringify(" +
		"speechSynthesis.getVoices().filter(function(v){return !v.localService;})" +
		".map(function(v){return v.name;}));}catch(e){return '[]';}})()", true)
	var lijst = JSON.parse_string(str(uit)) if uit != null else null
	return lijst if lijst is Array else []

# --------------------------------------------------------------- spreken

## Read `zin` aloud: as a person reads it (`UiTekst.spreektekst`), the voice of
## `_zoek`, a little slow, stopping whatever was still being said.  Without a
## voice nothing is heard, but the request is still kept (`gesproken()`) and
## printed, so the tests and `tools/speel.js` see that a tap asked for it.
func spreek(zin: String) -> void:
	if not aan or Snd.dempt():
		return
	var tekst := UiTekst.spreektekst(zin)
	if tekst.is_empty():
		return
	if not heeft_stem():
		_zoek()
	if spreekt():
		_gestopt += 1
	_gesproken.append(tekst)
	if _gesproken.size() > GESPROKEN_MAX:
		_gesproken.remove_at(0)
	print('[probe] spreek "%s" stem=%s' % [tekst, stem_naam()])
	gesproken_tekst.emit(tekst)
	if not heeft_stem():
		return
	if _nep:
		_nep_bezig = true
		return
	_nr += 1
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(tekst, _stem, VOLUME, TOON, TEMPO, _nr, true)

## Is a sentence still being spoken?
func spreekt() -> bool:
	if _nep:
		return _nep_bezig
	if not heeft_stem() or not _kan_tts():
		return false
	return DisplayServer.tts_is_speaking()

## Stop speaking (a card went, the sound went off).
func stil() -> void:
	if _nep:
		_nep_bezig = false
	elif heeft_stem() and _kan_tts():
		DisplayServer.tts_stop()

# ---------------------------------------------------------------- de schakelaar

func zet_aan(nieuw: bool) -> void:
	if nieuw == aan:
		return
	aan = nieuw
	if not aan:
		stil()
	bewaar()
	veranderd.emit()

func lees() -> void:
	if not FileAccess.file_exists(PAD):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(PAD))
	if d is Dictionary and int(d.get("versie", 0)) == VERSIE:
		aan = bool(d.get("aan", true))

func bewaar() -> void:
	var f := FileAccess.open(PAD, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"versie": VERSIE, "aan": aan}))
	f.close()

# ------------------------------------------------------------------- tests

## What was asked to be read aloud lately, oldest first.
func gesproken() -> Array[String]:
	return _gesproken.duplicate()

## How often a new sentence stopped one that was still being spoken.
func gestopt() -> int:
	return _gestopt

## Run `fn` and return every sentence it asked to be read aloud, in order.
func luister(fn: Callable) -> Array[String]:
	var hoorde: Array[String] = []
	var hoor := func(t: String) -> void: hoorde.append(t)
	gesproken_tekst.connect(hoor)
	fn.call()
	gesproken_tekst.disconnect(hoor)
	return hoorde

## A test pretends a Dutch voice exists (`naam`), or (`""`) that there is none.
## The engine is never called while pretending.
func doe_alsof(naam: String) -> void:
	_nep = true
	_nep_bezig = false
	_stem = naam
	_stem_naam = naam
	_stem_taal = "nl_NL" if not naam.is_empty() else ""
	veranderd.emit()

## The runner, before every test: no voice, nothing said, the switch on, no file.
func voor_test() -> void:
	var had := heeft_stem() or not aan
	_nep = true
	_nep_bezig = false
	_stem = ""
	_stem_naam = ""
	_stem_taal = ""
	_gesproken.clear()
	_gestopt = 0
	aan = true
	if FileAccess.file_exists(PAD):
		var dir := DirAccess.open("user://")
		if dir != null:
			dir.remove(PAD.get_file())
	if had:
		veranderd.emit()
