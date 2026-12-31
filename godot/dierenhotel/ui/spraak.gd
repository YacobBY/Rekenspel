class_name UiSpraak
extends RefCounted
## Het oor (2026-12-28, "Zeggen"; owner: "Voeg een optie toe om de nummers te
## zeggen in plaats van te schrijven. Met speech recognition" and, the same day,
## "Waarom werkt zeggen alleen met internet? We hebben toch lokale spraakmodellen
## ook in de andere games zitten?"): the hotel LISTENS to one utterance and hands
## on what the recogniser made of it.  One instance, `Ui.spraak`;
## `ui/zegvlak.gd` is the control a child sees, `core/getalwoord.gd` reads the
## number out of the words, `core/zegregel.gd` judges it.
##
##   if Ui.spraak.kan():
##       Ui.spraak.luister(func(uit: Dictionary) -> void: ...)
##
## What comes back, once per request, to the Callable and on `gehoord`:
##   {"soort": "tekst", "alternatieven": [{"tekst": "zevenentwintig", "zeker": 0.97}, ...],
##    "onbekend": false}
##         first what the recogniser wrote at the end of the utterance, with
##         `zeker` = the lowest confidence (0..1) it gives a word of it; then —
##         when it differs — what stood there just before its last pass (its
##         first impression, zeker 0.0).  This ear writes NUMBER WORDS only and
##         the word "iets" where something else was said ("zes iets zeven");
##         `onbekend` = there was such a something.  `"stellig": true` only from
##         a test's pretended ear that vouches for what it heard (`proef_hoor`)
##   {"soort": "stil"}                 it ended and nobody spoke
##   {"soort": "fout", "code": "…"}    not-allowed, audio-capture, bezet, microfoon,
##                                     laden, herkenner, weg, geen-api …
## and to the Callable alone, when ANOTHER request took the ear away:
##   {"soort": "afgebroken"}
## While a request runs `stand` tells how far it is: {"fase": "laden", "deel":
## 0..1} (the ear's model comes in: 40 MB the first time, from this device's
## storage after), "vraagt" (the browser asks whether the microphone may),
## "luistert" (say it now) and "stem" (somebody speaks).
##
## The recogniser runs ON THE DEVICE (`web/oor/`: Vosk/Kaldi compiled to wasm
## with a small Dutch model and a fixed list of number words, in a worker; the
## microphone worklet is taken over from Leesspel; the door to it is
## `window.dhShell.oor` in `web/shell.html`).  No sound and no text
## leaves the device, it needs no internet once the model is stored, and there is
## NO online recogniser behind it.  It exists only in the web export, on a secure
## page, in a browser with a microphone API, an audio worklet and WebAssembly
## SIMD (Chrome, Edge, Firefox, Safari of the last years) — not in the desktop or
## headless build.  Never listening by itself: only after a tap, one utterance,
## then the microphone is let go.
##
## **`luister` takes no number and no text**: the recogniser is never told the
## answer of the sum, nor anything else of the card (`tests/test_spraak.gd` reads
## the source for it).  Leesspel's ear is given the sentences on screen; for a
## sum that would turn any other number into the answer.
##
## A refusal that stays for the session (the microphone was denied, there is no
## microphone: `BLIJVEND`) makes `kan()` false from then on and emits
## `veranderd`, so the game stops offering "zeggen".  An ear that cannot come in
## or broke (`RUST`: no internet at the first use, a worker that died) rests for
## `RUST_S` seconds: `kan()` is false that long, cards get the slate, and then it
## may try again.
##
## Listening is neither maths nor play: nothing here talks to the rekenwacht.

## One outcome of one request (see above).
signal gehoord(uit: Dictionary)
## `kan()` changed: the ear was refused for good, rests, or a test pretends one.
signal veranderd()
## How far the running request (or `bereid`) is: {"fase", "deel"}.
signal stand(d: Dictionary)

## Errors that do not go away by asking again this session.
const BLIJVEND: Array[String] = ["not-allowed", "service-not-allowed", "audio-capture",
	"language-not-supported", "geen-api"]
## Errors after which the ear rests a while (`RUST_S`).
const RUST: Array[String] = ["laden", "herkenner"]
const RUST_S := 120.0
const ALT_MAX := 5
const LOG_MAX := 32

var _nep := false            ## a test pretends (`doe_alsof`, `voor_test`): the page is never called
var _nep_kan := false
var _oor = null              ## window.dhShell.oor (a JavaScriptObject), web only
var _cb = null               ## the callbacks: kept, or they are collected
var _cb_vraag = null
var _web_kan := false
var _kapot := ""             ## the code of an error that stays (`BLIJVEND`), "" = none
var _rust_tot := -1.0        ## the ear rests until this moment (s on `klok`), -1 = it does not
var _bezig := false
var _nr := 0                 ## our own count of the requests
var _web_nr := -1            ## the page's number of the request that runs
var _op := Callable()
var _log: Array[Dictionary] = []
var _gevraagd := 0
var _bereid := 0             ## how often `bereid` reached the page (or would have)
var _deel := -1.0            ## the model: -1 not asked for, 0..1 coming in, 1 there
var _fase := ""              ## the last `stand` of the running request
## Seconds, for the rest after a failure; a test puts its own clock here.
var klok: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0

func _init() -> void:
	if OS.has_feature("web"):
		_koppel()

## The page's ear (`web/shell.html`), with our callbacks on it.
func _koppel() -> void:
	var dh = JavaScriptBridge.get_interface("dhShell")
	if dh == null:
		return
	var oor = dh.oor
	if oor == null:
		return
	_oor = oor
	_cb = JavaScriptBridge.create_callback(_op_web)
	_cb_vraag = JavaScriptBridge.create_callback(_op_vraag)
	_web_kan = bool(_oor.zet(_cb, _cb_vraag))
	print("[probe] oor klaar kan=%d" % (1 if _web_kan else 0))

# ------------------------------------------------------------------ luisteren

## Is there an ear?  (The web export in a browser with a recogniser, and no
## refusal that stays.)
func kan() -> bool:
	if not _kapot.is_empty() or rust():
		return false
	if _nep:
		return _nep_kan
	return _oor != null and _web_kan

## Is it listening now?
func bezig() -> bool:
	return _bezig

## The code of the refusal that switched the ear off for this session, or "".
func kapot() -> String:
	return _kapot

## Does the ear rest after a failure (`RUST`)?
func rust() -> bool:
	return _rust_tot >= 0.0 and float(klok.call()) < _rust_tot

## The ear's model: -1.0 not asked for yet, 0..1 coming in, 1.0 there.
func laad_deel() -> float:
	return _deel

func geladen() -> bool:
	return _deel >= 1.0

## The last `stand` of the request that runs ("" = none yet, or nothing runs).
func fase() -> String:
	return _fase if _bezig else ""

## Fetch the ear and its model NOW, without listening, so that a tap on the
## microphone listens at once (a zegvlak asks for it when it comes on screen —
## only a hotel that answers by speaking ever shows one).  Progress on `stand`.
func bereid() -> void:
	if not kan() or geladen():
		return
	_bereid += 1
	if _nep:
		_zet_deel(1.0)
		return
	if _deel < 0.0:
		_deel = 0.0
	_oor.bereid()

func _zet_deel(d: float) -> void:
	_deel = clampf(d, 0.0, 1.0)
	stand.emit({"fase": "klaar" if _deel >= 1.0 else "laden", "deel": _deel})

## Listen to ONE utterance.  The outcome comes later, once, to `op` (if given)
## and on `gehoord`.  A request that is still running ends for its own `op`
## with {"soort": "afgebroken"}.  False (and a "fout" outcome at once) when
## there is no ear.
func luister(op: Callable = Callable()) -> bool:
	if _bezig:
		var oud := _op
		_bezig = false
		_op = Callable()
		if oud.is_valid():
			oud.call({"soort": "afgebroken"})
	_gevraagd += 1
	_nr += 1
	_op = op
	if not kan():
		print("[probe] oor luister nr=%d kan=0" % _nr)
		_bezig = true
		_lever({"soort": "fout", "code": _kapot if not _kapot.is_empty() else ("laden" if rust() else "geen-api")})
		return false
	_bezig = true
	_fase = ""
	print("[probe] oor luister nr=%d" % _nr)
	if _nep:
		_deel = 1.0
		_meld_stand({"fase": "luistert", "deel": -1.0})
	else:
		# no argument, ever: the recogniser may not know the answer (see above)
		_web_nr = int(_oor.luister())
	return true

## Stop listening.  Nothing is reported for the request that ran.
func stop() -> void:
	if not _bezig:
		return
	_bezig = false
	_fase = ""
	_op = Callable()
	print("[probe] oor stop nr=%d" % _nr)
	if not _nep and _oor != null:
		_oor.stop()

## The page reports an outcome (a JSON string).  Handed on in the game's own
## turn, not inside the browser's event.
func _op_web(args: Array) -> void:
	if args.is_empty():
		return
	var d = JSON.parse_string(str(args[0]))
	if d is Dictionary:
		_van_web.call_deferred(d)

func _van_web(d: Dictionary) -> void:
	if str(d.get("soort", "")) == "stand":
		_van_stand(d)
		return
	if not _bezig or int(d.get("nr", -1)) != _web_nr:
		return                # of a request that was stopped or replaced
	_lever(d)

## The page tells how far it is: of the running request, or (nr 0) of `bereid`.
func _van_stand(d: Dictionary) -> void:
	var nr := int(d.get("nr", 0))
	var f := str(d.get("fase", ""))
	if f == "laden" or f == "klaar":
		_deel = 1.0 if f == "klaar" else clampf(float(d.get("deel", 0.0)), 0.0, 1.0)
	elif f == "mis":
		_deel = -1.0
	elif f == "luistert" or f == "stem":
		_deel = 1.0
	if nr != 0 and (not _bezig or nr != _web_nr):
		return
	_meld_stand({"fase": f, "deel": float(d.get("deel", -1.0))})

func _meld_stand(d: Dictionary) -> void:
	if _bezig and str(d["fase"]) != "klaar" and str(d["fase"]) != "mis":
		_fase = str(d["fase"])
	stand.emit(d)

## `tools/oor.js`: the page asks the game to listen, as a tap on a microphone
## does (`dhShell.oor.spel()`).
func _op_vraag(_args: Array) -> void:
	luister.call_deferred()

## An outcome in the form this class promises, whatever came in.
static func schoon(d: Dictionary) -> Dictionary:
	match str(d.get("soort", "")):
		"tekst":
			var alt: Array = []
			var ruw = d.get("alternatieven", [])
			if ruw is Array:
				for a in ruw:
					var tekst := ""
					var zeker := 0.0
					if a is Dictionary:
						tekst = str(a.get("tekst", ""))
						zeker = clampf(float(a.get("zeker", 0.0)), 0.0, 1.0)
					else:
						tekst = str(a)
					if not tekst.strip_edges().is_empty() and alt.size() < ALT_MAX:
						alt.append({"tekst": tekst, "zeker": zeker})
			if alt.is_empty():
				return {"soort": "stil"}
			var uit := {"soort": "tekst", "alternatieven": alt, "onbekend": bool(d.get("onbekend", false))}
			if bool(d.get("stellig", false)):
				uit["stellig"] = true
			return uit
		"fout":
			var code := str(d.get("code", ""))
			return {"soort": "fout", "code": code if not code.is_empty() else "onbekend"}
	return {"soort": "stil"}

func _lever(ruw: Dictionary) -> void:
	var uit := schoon(ruw)
	var op := _op
	_bezig = false
	_fase = ""
	_op = Callable()
	_log.append(uit)
	if _log.size() > LOG_MAX:
		_log.remove_at(0)
	print(_probe(uit))
	var was := kan()
	if str(uit["soort"]) == "fout" and BLIJVEND.has(str(uit["code"])) and _kapot.is_empty():
		_kapot = str(uit["code"])
	elif str(uit["soort"]) == "fout" and RUST.has(str(uit["code"])) and not rust():
		_rust_tot = float(klok.call()) + RUST_S
		_deel = -1.0
	if op.is_valid():
		op.call(uit)
	gehoord.emit(uit)
	if was != kan():
		veranderd.emit()

func _probe(uit: Dictionary) -> String:
	match str(uit["soort"]):
		"tekst":
			var delen: Array[String] = []
			for a in (uit["alternatieven"] as Array):
				delen.append(str(a["tekst"]))
			return '[probe] oor gehoord nr=%d soort=tekst "%s" zeker=%.2f' % [_nr, "|".join(delen),
				float((uit["alternatieven"] as Array)[0]["zeker"])]
		"fout":
			return "[probe] oor gehoord nr=%d soort=fout code=%s" % [_nr, str(uit["code"])]
	return "[probe] oor gehoord nr=%d soort=stil" % _nr

# ------------------------------------------------------------------- tests

## A test pretends there is an ear (`aan`), or that there is none.  The page is
## never called while pretending; `proef_hoor` / `proef_stil` / `proef_fout`
## are what it hears.
func doe_alsof(aan := true) -> void:
	var was := kan()
	_nep = true
	_nep_kan = aan
	_kapot = ""
	_rust_tot = -1.0
	_deel = -1.0
	_fase = ""
	_bezig = false
	_op = Callable()
	if was != kan():
		veranderd.emit()

## The pretend ear is this far (a test of the loading state): "laden" with a
## `deel`, "vraagt", "luistert", "stem".  As the page reports it.
func proef_stand(f: String, deel := -1.0) -> void:
	if f == "laden":
		_deel = clampf(deel, 0.0, 1.0)
	elif f == "luistert" or f == "stem" or f == "klaar":
		_deel = 1.0
	_meld_stand({"fase": f, "deel": deel})

## How often something asked the page to fetch the ear ahead of a tap.
func bereid_gevraagd() -> int:
	return _bereid

## The pretend ear hears this: the alternatives as Strings or as {"tekst",
## "zeker"}.  With a `zeker` (0..1) it reports as the real ear does — the first
## alternative gets that confidence, the others 0.0, and `Zegregel` wants
## another number twice before it is a miss.  WITHOUT one (the default) it is an
## ear that vouches for what it heard (`"stellig": true`, confidence 1.0): a
## test about something else gets its miss from one utterance.  False when
## nobody listens — then nothing is heard.
func proef_hoor(alternatieven: Array, zeker := -1.0, onbekend := false) -> bool:
	if not _bezig:
		return false
	var alt: Array = []
	for i in alternatieven.size():
		var a = alternatieven[i]
		if a is Dictionary:
			alt.append(a)
		else:
			alt.append({"tekst": str(a), "zeker": (zeker if zeker >= 0.0 else 1.0) if i == 0 else 0.0})
	var uit := {"soort": "tekst", "alternatieven": alt, "onbekend": onbekend}
	if zeker < 0.0:
		uit["stellig"] = true
	_lever(uit)
	return true

## The pretend ear hears nobody.
func proef_stil() -> bool:
	if not _bezig:
		return false
	_lever({"soort": "stil"})
	return true

## The pretend ear fails with `code` ("network", "not-allowed" …).
func proef_fout(code: String) -> bool:
	if not _bezig:
		return false
	_lever({"soort": "fout", "code": code})
	return true

## How often something asked to listen, and what came back, oldest first.
func gevraagd() -> int:
	return _gevraagd

func gehoord_lijst() -> Array[Dictionary]:
	return _log.duplicate(true)

## Run `fn` and return every outcome that came back while it ran.
func luister_naar(fn: Callable) -> Array[Dictionary]:
	var hoorde: Array[Dictionary] = []
	var hoor := func(uit: Dictionary) -> void: hoorde.append(uit)
	gehoord.connect(hoor)
	fn.call()
	gehoord.disconnect(hoor)
	return hoorde

## The runner, before every test: no ear, nobody listening, nothing heard.
func voor_test() -> void:
	var was := kan()
	_nep = true
	_nep_kan = false
	_kapot = ""
	_rust_tot = -1.0
	_deel = -1.0
	_fase = ""
	_bereid = 0
	klok = func() -> float: return Time.get_ticks_msec() / 1000.0
	_bezig = false
	_op = Callable()
	_log.clear()
	_gevraagd = 0
	_nr = 0
	if was != kan():
		veranderd.emit()
