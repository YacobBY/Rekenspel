extends MiniGame
## G3 — HET HINKELPAD (games-b.md §3).
##
## In the garden, in the strip `Rooms.get_kamer("tuin").zones.hinkel`, a NUMBER
## LINE of stepping stones runs from 0 to E.  A little wooden staircase with the
## target number baked into it stands on the target stone.  The guest stands on
## a start stone; the child first picks the HOP SIZE and then the NUMBER OF
## HOPS, and the animal hops from stone to stone, counting along.
##
## Both questions are maths (owner, 2026-10-08: "het moet niet mogelijk zijn om
## rekenen over te slaan en rekenen moet minstens 50% van de interactie zijn"):
## the hop-size strip holds ONE size that lands exactly on the staircase between
## two classic slips that do not divide the distance (`sprong_strook`, since
## 2026-12-11; an older stand keeps `sprong_keuzes`), so picking a size is a
## real question; and a wrong NUMBER of hops is no longer
## hopped — he does not move, he is disappointed — `sip` with `🔄 Nog een
## keer` — and the SAME card stays.  No help follows a miss (owner, 2026-09-24:
## "Nee geef geen hulp na fouten.  Kinderen moeten zelf leren rekenen"): no
## counting line on the card, no bubble that says he is short or too far, no
## card that says which way to hop.  A question with a miss comes back
## unchanged after any exit: a reload, a new day, a change of N or band, or
## another animal picked on the game bar (`start`).
##
## Every number comes from `Sommen.Hinkel.*` (architecture.md §2, F1): this file
## never re-implements a generator.  What lives here is the world: two voxel
## models, where everything stands, the sentences, and the turn.
##
## Three rows in depth, deliberately apart (games-b.md §3.3): the stones on
## z = 41, the staircase on z = 45 (IN FRONT of the stones, or it disappears
## behind the number plates of the stones to its right) and the animal's walking
## line on z = 44 — only at the end does it step to z = 47 and stand ON the
## staircase.  Because a piece three voxels towards the viewer sits six pixels
## further left on screen, every row gets exactly that difference added to its x
## (`_x_op_rij`), so `x - z` is equal for all rows and everything stays in the
## same screen column as its own stone.
##
## The stones and the staircase are LOOSE DECOR and cost not one button: a
## number per stone could never be a hotspot, because the button layer holds
## sixteen per room.  The guest's own number is the one chip on screen.

# ------------------------------------------------------------------ maten

const STENEN_MAX := 21          ## the most stones a band can have

## The height of the target board on the little staircase, in voxels: a full row
## (8) above the highest plate the path itself carries (`_trap_model`).
const TRAP_BORD := 18

## An upright phone (`Ui.staand`): the number plates stand IN FRONT of the
## stones, like the numbers under a number line, this many voxels along both
## axes (so in the same screen column).  Behind the stones, where they stand on
## every other screen, the animal hid three of the six numbers — and there the
## camera stands so close that he is a third of the path wide.
const BORD_VOOR := 10.0
## The room is drawn in the order of x + z, so an animal further along the path
## came out over a plate that stands before it.  This much further forward and
## as much higher is the same place on the glass, drawn after him.
const BORD_DIEP := 8.0
## ... and there the target board hangs this high, over the head of any animal:
## at `TRAP_BORD` it hung right over his face.
const TRAP_BORD_STAAND := 27
## ... and the animal's own number hangs this many voxels (x and z) back from the
## middle of his back, away from the target, so the two never meet.
const TAG_TERUG := 4.0
const DOELBORD := "hk_doelbord"

## Voxels of daylight between two number plates (`_bord_dx`).  One voxel is `2*g`
## px wide on screen and the outline eats `g / 2,6` px off either side, so at two
## voxels even the smallest voxel size (g = 2) keeps two real pixels of white
## between two numbers; at one voxel they would share a pixel column.
const BORD_LOS := 2.0

const STEEN_MARGE := 2.5        ## voxels from his stone: he stands on it (`_op_start_steen`)
const VRIJ_S := 2.0             ## how often the strip is swept clear again
const EIND_S := 4.6             ## and how long the finished card stays readable
const LEEG_S := 1.8             ## "nog geen gasten" and then close

## The garden zone, as a fallback if `Rooms` ever moves it.
const ZONE_TERUG := {"x0": 24, "x1": 100, "z0": 34, "z1": 50}

const DIER_ICO := {"puppy": "🐶", "poes": "🐱", "konijn": "🐰", "gans": "🦆", "vos": "🦊", "varken": "🐷",
	"beer": "🐻", "kikker": "🐸", "pinguïn": "🐧", "olifant": "🐘"}
const DIER_ICO_ANDERS := "🐾"
## The jump question (until 2026-12-06 "Kies je sprong", which never said
## which jump): 5 words / 24 characters, shorter than the first line, so the
## card is no wider than it was and keeps the stones in view.
const T_WELKE := "Welke sprong komt op %d?"

## The rule of the hop-size strip a NEW turn gets (`_nieuwe_stand`): 2 =
## exactly one size that fits between two that do not divide the distance
## (2026-12-11, `sprong_strook`).  A stand without the field is rule 1.
const STROOK_REGEL := 2
## The hop sizes of rule 2: every table of 2 to 10 — end of groep 4 knows them
## all (AGENTS.md §1, band 4 since 2026-11-15).
const MAAT_MIN := 2
const MAAT_MAX := 10

# colours from the same warm palette as the rooms
const STEEN := Color("#C7C2B4")
const STEEN_TOP := Color("#DAD5C6")
const STEEN_G := Color("#BFAE92")
const STEEN_G_TOP := Color("#D8CBAE")
const BORD := Color("#FFFDF6")
const INKT := Color("#4A3B33")
const HOUT := Color("#D0A87A")
const HOUT_D := Color("#B98F62")
const HOUT_L := Color("#E2C094")
const VLAG := Color("#F5B0C2")

## Digits of 3 x 5 voxels.  The plate is ONE slab one voxel thick with the digit
## painted onto that same slab — not as little blocks in front of it.  That is
## the difference between a readable number and a row of brown bumps: the face
## looking at the viewer (+z) gets a flat, sharp pattern of 2 x 2 css-px per
## font point instead of twenty cubes with three faces each.
const CIJFER := {
	"0": ["111", "101", "101", "101", "111"],
	"1": ["010", "110", "010", "010", "111"],
	"2": ["111", "001", "111", "100", "111"],
	"3": ["111", "001", "111", "001", "111"],
	"4": ["101", "101", "111", "001", "001"],
	"5": ["111", "100", "111", "001", "111"],
	"6": ["111", "100", "111", "101", "111"],
	"7": ["111", "001", "010", "010", "010"],
	"8": ["111", "101", "111", "101", "111"],
	"9": ["111", "101", "111", "001", "111"],
}

# ------------------------------------------------------------------ stand

## The turn.  Lives in `ctx.data()["stand"]`, so it survives a reload; a promise
## never does (architecture.md §6.2 rule 3).
var _s: Dictionary = {}
var _kaart: Ui.Kaart = null
var _opzij: Array[String] = []      ## guests we sent off the strip
var _hop_nr := 0                    ## every hop series gets a number
var _wacht_loopt := false           ## exactly ONE wait for the guest at a time
var _mis_nr := 0                    ## every miss gets a number (`_mis`)
var _t0 := 0
var _uit_kader: Callable = Callable()
var _borden_voor := false           ## the plates stand in front (an upright phone)

# =================================================================== aanmelding

func definitie() -> Dictionary:
	# The entry button hangs on the hok — the fixed object the hinkel strip lies
	# in front of — and slides with dx/dz exactly onto the first stone, because
	# our own stones are loose decor that only exists once `start()` ran.
	var m := _pad_maat_van(3)
	var hok := {"x": 67.0, "z": 19.0}
	var r = Rooms.get_kamer("tuin")
	if r != null:
		for stuk in r.decor:
			if str(stuk.get("n", "")) == "hok":
				hok = {"x": float(stuk["x"]), "z": float(stuk["z"])}
				break

	# The three callables below are read by the hotel long after this node has
	# been freed (the registry instantiates the scene only to read this record),
	# so not one of them touches `self`: they read the autoloads and the
	# dictionary they captured, exactly as `games/_voorbeeld/spel.gd` does.
	var wil_spelen := func(s: Dictionary) -> Dictionary:
		for g in s.get("gasten", []):
			if str(g.get("bed", "")).is_empty():
				continue
			if str(g.get("behoefte", "")) == "spelen" and not bool(g.get("blij", false)):
				return g
		return {}

	var taak := {"id": "hinkel", "icoon": "🪨", "kamer": "tuin", "prio": 5}
	# games-b.md §3.2: `prio` is a READ FUNCTION in the HTML, because `hotel.js`
	# reads it again at every redraw — 2 while a guest is waiting to play, 5
	# otherwise.  Why not always 1: the board holds three cards and a card that
	# was just ticked keeps its tick for the rest of the day; a fixed prio 1
	# pushed exactly that tick off the board.
	# `Hotel.spel_taken()` reads `prio` as a plain int (see "Contract gaps" in
	# the report), and it calls `wanneer` BEFORE it reads `prio`, so the read
	# function lives here without touching a shared file.  The record is fetched
	# from the registry instead of captured: a lambda that captures the very
	# dictionary it is stored in is a reference cycle, and GDScript collects
	# none — the engine then reports leaked instances at exit.
	taak["wanneer"] = func(s: Dictionary) -> bool:
		var t: Dictionary = Games.definitie("hinkel").get("taak", {})
		if not t.is_empty():
			t["prio"] = 2 if not (wil_spelen.call(s) as Dictionary).is_empty() else 5
		for g in s.get("gasten", []):
			if not str(g.get("bed", "")).is_empty():
				return true
		return false
	taak["tekst"] = func(s: Dictionary) -> String:
		var g: Dictionary = wil_spelen.call(s)
		return "%s wil hinkelen" % str(g["naam"]) if not g.is_empty() \
			else "Hinkel op de stenen"

	# The stones stay on the path while no turn runs (owner, 2026-09-23: "Dan
	# hangt elk spel aan iets wat je echt ziet"): band 3's eleven plain stones —
	# the big ones on 0, 5 and 10 — with no plates.  No staircase: it stands on
	# the target of a turn.  A turn replaces them by its own.
	var rust: Array = []
	for i in int(m["stenen"]):
		rust.append({"id": "rust_hk_steen%d" % i, "model": "hinkel_steen",
			"x": float(m["eerste"]) + float(m["steek"]) * float(i), "z": float(m["zSteen"]),
			"params": {"groot": i % 5 == 0}})
	return {
		"naam": "Hinkelpad",
		"kamer": "tuin",
		"stub": false,
		"wens": "spelen",
		"hotspot": {"obj": "hok", "icoon": "🪨", "label": "Hinkelen", "hoog": 6,
			"dx": JsGetal.rond(float(m["eerste"]) - float(hok["x"])),
			"dz": JsGetal.rond(float(m["zSteen"]) - float(hok["z"])),
			"rust": "rust_hk_steen0"},
		"modellen": modellen(),
		"rust": rust,
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": taak,
		# an upright phone stands closer to the path (`World.zet_dichtbij`)
		"dichtbij": {"van": Vector2(43.5, 22.5), "tot": Vector2(87.5, 66.5), "hoog": 25},
	}

# =================================================================== start/stop

func start(_c: SpelCtx) -> void:
	_registreer_modellen()
	var lijst := _spelers()
	if lijst.is_empty():
		_geen_gasten()
		return
	var d := ctx.data()
	var n := _gasten().size()
	var band: int = ctx.state.band()
	var dag := int(ctx.state.s["dag"])
	_s = d.get("stand", {})
	# the animal the child picked on the game bar hops, if he may (owner,
	# 2026-09-23); half a path of another animal is simply not finished
	var wil := ctx.voorkeur(spelers())
	# half a turn from the save may go on, but only when the day, the number of
	# guests, the band AND the guest still match — and when it is the picked
	# animal's: another animal's is dropped, and he makes room (`weg`)
	var hervat := not (_s.is_empty() or str(_s.get("fase", "")) == "af"
			or int(_s.get("dag", 0)) != dag or int(_s.get("N", -1)) != n
			or int(_s.get("band", 0)) != Sommen.Hinkel.band_of(band)
			or str(_s.get("gast", "")).is_empty()
			or State.gast_van(str(_s.get("gast", ""))).is_empty())
	# ... except a question that was missed: it comes back unchanged after a new
	# day, a change of N or band, and whoever the child picks on the game bar
	# (wave-2 rule R2: no easier question in its place)
	var mis_open := int(_s.get("mis", 0)) > 0 and str(_s.get("fase", "")) != "af" \
			and not str(_s.get("gast", "")).is_empty() \
			and not State.gast_van(str(_s.get("gast", ""))).is_empty()
	if mis_open:
		hervat = true
	var weg := ""
	if hervat and not mis_open and not wil.is_empty() and wil != str(_s.get("gast", "")):
		weg = str(_s.get("gast", ""))
		hervat = false
	if not hervat:
		_s = _nieuwe_stand(n, band, dag, str(lijst[0]["id"]) if wil.is_empty() else wil)
		d["stand"] = _s
	ctx.speelt(str(_s.get("gast", "")))
	_t0 = Time.get_ticks_msec()
	if str(_s["fase"]) == "hop":
		_s["fase"] = "sprong"          # a hop survives no reload
	_hop_nr += 1
	_opzij.clear()
	_wacht_loopt = false
	_zet_decor()
	_uit_kader = ctx.ui.op_kader(_op_kader)
	State.bewaar()
	_haal_gast()                       # the card comes once he stands on his stone
	# who hopped the dropped path makes room, or turns back on his way here;
	# on the stones the loop below sends him to the grass like any other guest
	if not weg.is_empty() and weg != str(_s.get("gast", "")):
		ctx.laat_gaan(weg)
	_houd_vrij_lus()                   # the other guests off the stones

func stop() -> void:
	_hop_nr += 1                       # running hop series decide nothing more
	# A pose is a NEW order, so the promise of `stappen` falls false and the
	# animal does not hang in the air when the game stops mid-jump.
	if not _s.is_empty() and str(_s.get("fase", "")) == "hop" \
			and not str(_s.get("gast", "")).is_empty():
		ctx.wereld.pose(str(_s["gast"]), "wacht")
	_laat_los()
	if _uit_kader.is_valid():
		_uit_kader.call()
		_uit_kader = Callable()
	_kaart = null
	ctx.hotspots.wis_alles()
	ctx.hotspots.laat()
	# `Games.stop()` wipes our loose decor as well; this one line makes the
	# clean-up independent of who calls stop().
	ctx.wereld.decor_wis_eigenaar(ctx.id)
	State.bewaar()

## No guest with a bed: one word on the hok and then the game closes itself.
func _geen_gasten() -> void:
	var hok: Dictionary = ctx.wereld.mik("hok", "tuin")
	ctx.ui.wolk({"id": "hk_leeg", "kamer": "tuin",
		"x": float(hok.get("x", 67.0)), "z": float(hok.get("z", 19.0)),
		"hoog": 26.0, "icoon": "🛏", "tekst": "nog geen gasten",
		"vlak": ctx.wereld.vlak_van("hok", float(hok.get("x", 67.0)),
			float(hok.get("z", 19.0)), 0.0)})
	_leeg_straks()

func _leeg_straks() -> void:
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg("hk_leeg")
	ctx.sluit()

func _nieuwe_stand(n: int, band: int, dag: int, gast_id: String) -> Dictionary:
	var b := Sommen.Hinkel.beurt(n, band, dag)
	return {"dag": dag, "N": n, "band": int(b["band"]), "E": int(b["E"]),
		"stap": int(b["stap"]), "gast": gast_id, "s": int(b["s"]),
		"doel": int(b["doel"]), "sprong": 0, "n": int(b["n"]), "hops": 0,
		"tel": 0, "fase": "sprong", "melding": "",
		"missers": 0, "pogingen": 0, "ster": 0, "wens": 0, "mis": 0,
		# 2026-12-11: the hop-size strip of THIS turn follows rule 2 (one size
		# that fits); a stand from an older save has no such field and keeps the
		# strip it had (R2: an open question comes back unchanged)
		"strook": STROOK_REGEL}

# =================================================================== de gasten

## Guests with a bed.  `N` for the generator is this count (games-b.md §3.4).
func _gasten() -> Array:
	var uit: Array = []
	for g in State.s["gasten"]:
		if not str(g.get("bed", "")).is_empty():
			uit.append(g)
	return uit

## Whoever wishes 🧶 `spelen` and is not happy yet plays first; then whoever is
## already in the garden, so nobody has to walk half the hotel first.
func _spelers() -> Array:
	var alle := _gasten()
	var wil: Array = []
	for g in alle:
		if str(g.get("behoefte", "")) == "spelen" and not bool(g.get("blij", false)):
			wil.append(g)
	var lijst: Array = wil if not wil.is_empty() else alle
	var in_tuin: Array = []
	var elders: Array = []
	for g in lijst:
		var d = ctx.wereld.dier(str(g.get("id", "")))
		if d != null and d.kamer == "tuin":
			in_tuin.append(g)
		else:
			elders.append(g)
	return in_tuin + elders

## Who may hop when the child picks the animal himself (the game bar): every
## guest with a bed, in check-in order.  `_spelers` stays the game's own order
## when nobody was picked.
func spelers() -> Array:
	var uit: Array = []
	for g in _gasten():
		uit.append(str(g.get("id", "")))
	return uit

func _gast() -> Dictionary:
	if _s.is_empty():
		return {}
	return State.gast_van(str(_s.get("gast", "")))

func _naam() -> String:
	var g := _gast()
	return str(g.get("naam", "De gast")) if not g.is_empty() else "De gast"

func _ico(g: Dictionary) -> String:
	return str(DIER_ICO.get(str(g.get("soort", "")), DIER_ICO_ANDERS))

# =================================================================== maatvoering

func _zone() -> Dictionary:
	var r = Rooms.get_kamer("tuin")
	if r != null and r.zones.has("hinkel"):
		var z: Dictionary = r.zones["hinkel"]
		if z.has("x0"):
			return z
	return ZONE_TERUG

## Every measurement of the path, in voxels — so it is screen-size free.
func _pad_maat_van(band: int) -> Dictionary:
	var b := Sommen.Hinkel.band_of(band)
	var z := _zone()
	var n := int(Sommen.Hinkel.BAND[b]["stenen"])
	var eerste := float(z["x0"]) + 3.0
	var laatste := float(z["x1"]) - 3.0
	var zs := float(JsGetal.rond((float(z["z0"]) + float(z["z1"])) / 2.0) - 1)
	return {"eerste": eerste, "laatste": laatste, "stenen": n,
		"steek": (laatste - eerste) / float(maxi(1, n - 1)),
		"zSteen": zs, "zDier": zs + 3.0, "zTrap": zs + 4.0, "zTop": zs + 6.0}

func _pad_maat() -> Dictionary:
	return _pad_maat_van(int(_s.get("band", 3)))

## The x of number `n` on the line (0 = the first stone, E = the last).
func _x_van(n: float, band: int) -> float:
	var m := _pad_maat_van(band)
	var e := float(Sommen.Hinkel.BAND[Sommen.Hinkel.band_of(band)]["E"])
	return float(m["eerste"]) + (float(m["laatste"]) - float(m["eerste"])) * n / e

## The same number on another depth row, shifted so that `x - z` stays equal and
## everything keeps standing in the same screen column as its stone.
func _x_op_rij(n: float, z0: float, band: int) -> float:
	return _x_van(n, band) + (z0 - float(_pad_maat_van(band)["zSteen"]))

func _dier_x(n: float) -> float:
	var band := int(_s.get("band", 3))
	return _x_op_rij(n, float(_pad_maat_van(band)["zDier"]), band)

## The number stone `i` stands for.  EVERY stone has one — it is the plate that
## not every stone wears (`_steen_getal`), while the big, darker tick stones
## count in fives and tens along the whole line.
func _steen_waarde(i: int, band: int) -> int:
	return i * int(Sommen.Hinkel.BAND[Sommen.Hinkel.band_of(band)]["stap"])

## Which stone wears a number PLATE?  Band 3: every stone (a one-character plate
## is 5 voxels = 10*g px on a pitch of 7 voxels = 14*g px, so they read).
## Band 4/5: only every twentieth — 0, 20, 40, 60, 80, 100.  The stones lie
## 3,5 voxels apart there, so a plate on every ten stood 7*g px apart while it is
## itself 18*g px wide: the tens smudged into one white ribbon.  Every FOURTH
## stone leaves 4 * 3,5 = 14 voxels = 28*g px between two plates against those
## 18*g px, and the widest plate of all ("100", 26*g px) still has room.
## -1 means "no plate".
func _steen_getal(i: int, band: int) -> int:
	var b := Sommen.Hinkel.band_of(band)
	var n := _steen_waarde(i, b)
	if b == 3:
		return n
	return n if i % 4 == 0 else -1

## How high does the plate hang?  Two plates at the same height must stand clear
## of each other: in band 3 only "10" is two characters wide and goes one row up.
## Band 4/5 keeps every plate low — with one plate per twenty they no longer
## touch, and a number line reads as a LINE: the old alternating lift made two
## rows of numbers of it, and the child had to find out which number belonged to
## which stone.
func _rij_van_steen(i: int, band: int) -> int:
	var b := Sommen.Hinkel.band_of(band)
	var n := _steen_getal(i, b)
	if n < 0 or b != 3:
		return 0
	return 1 if str(n).length() > 1 else 0

## Where the plate hangs sideways, in voxels.  It keeps `BORD_LOS` voxels clear
## of the plate on its LEFT (`links` is that plate's right edge) and it stays
## inside the strip as long as that costs its neighbour nothing.
##
## The widest number of a line always stands on the LAST stone — "10" is 9 voxels
## wide against a pitch of 7, "100" is 13 against a pitch of 14 — and the strip
## ends three voxels behind that stone.  Pulling such a plate back inside the
## strip is exactly what pushed it into its neighbour: "9" and "10", and "80" and
## "100", ran together into one white ribbon.  The garden itself runs on to 130
## and the plates are loose decor without a button, so a plate rather hangs over
## the end of the strip than over the number beside it.
func _bord_dx(x: float, txt: String, links := -INF) -> int:
	var z := _zone()
	var hw := float(_getal_breed(txt)) / 2.0 + 1.0
	var dx := 0.0
	if x - hw < float(z["x0"]):
		dx = float(z["x0"]) - (x - hw)
	if x + hw > float(z["x1"]):
		dx = float(z["x1"]) - (x + hw)
	return JsGetal.rond(maxf(dx, links + BORD_LOS - (x - hw)))

# =================================================================== de modellen

static func _getal_breed(txt: String) -> int:
	return txt.length() * 4 - 1

func _registreer_modellen() -> void:
	for naam in modellen():
		Art.registreer_model(naam, modellen()[naam])

## The two models, as functions of the SCRIPT: the registry draws the resting
## stones with them long after the instance it scanned was freed.
func modellen() -> Dictionary:
	return {"hinkel_steen": Callable(get_script(), "_steen_model"),
		"hinkel_bord": Callable(get_script(), "_bord_model"),
		"hinkel_trap": Callable(get_script(), "_trap_model")}

## The number plate: one slab, one voxel thick, with the digits painted on it.
static func _bak_getal(v: Array, txt: String, dx: float, y0: int, zp: int) -> void:
	var w := _getal_breed(txt)
	var x0 := JsGetal.rond(dx - float(w - 1) / 2.0)
	for r in range(-1, 6):
		for c in range(-1, w + 1):
			var aan := false
			if r >= 0 and r <= 4 and c >= 0 and c < w:
				@warning_ignore("integer_division")
				var i := c / 4
				var kol := c - i * 4
				var rij: Array = CIJFER.get(txt.substr(i, 1), [])
				aan = kol < 3 and not rij.is_empty() \
					and str(rij[r]).substr(kol, 1) == "1"
			v.append({"x": x0 + c, "y": y0 + 4 - r, "z": zp,
				"k": INKT if aan else BORD})

## `hinkel_steen` — a flat stepping stone; every fifth (band 3) or every tenth
## (band 4/5) is bigger and darker, so the path carries its own tick marks.  A
## stone with a number wears its plate BEHIND it, just peeping over the top: it
## covers nothing, and the path stays a path instead of becoming a fence.
static func _steen_model(p: Dictionary) -> Array:
	var v: Array = []
	var getal := int(p.get("getal", -1))
	var groot := bool(p.get("groot", false))
	var kl := STEEN_G if groot else STEEN
	var top := STEEN_G_TOP if groot else STEEN_TOP
	var b := 5 if groot else 4
	@warning_ignore("integer_division")
	var half := b / 2
	ArtVorm.bx(v, -half, 0, -2, b, 2, 5, kl)
	ArtVorm.verf(v, -3, 3, 1, 1, -2, 2, top)
	if getal >= 0:
		var y0 := 2 + int(p.get("rij", 0)) * 8
		_bak_getal(v, str(getal), float(p.get("dx", 0)), y0, -3)
	return v

## `hinkel_bord` — the number plate of a stone on its own, standing on the grass
## (an upright phone, `BORD_VOOR`).
static func _bord_model(p: Dictionary) -> Array:
	var v: Array = []
	_bak_getal(v, str(int(p.get("getal", 0))), float(p.get("dx", 0)), 1, 0)
	return v

## `hinkel_trap` — three treads climbing with the path (towards +x), each with a
## light top and a dark riser, and a MAST above them carrying the target number
## and its pink flag.  The TARGET NUMBER sits in this model and not in a loose
## chip: two chips (the guest's number and the staircase's) landed exactly on top
## of each other at the end of a turn.
##
## The mast is what makes the target findable.  The board used to hang two voxels
## over the top tread (y 9..15), and at the end of a turn the guest stands ON
## that tread: measured from its own floor point a rabbit reaches 34 voxel-px and
## it stands five voxel-px lower on screen, so it swallowed the number AND its
## flag — the very thing the child is aiming at.  The board on `TRAP_BORD`
## (y 17..23) and the flag on y 24 clear the tallest guest by four voxel-px at
## every voxel size, and the pole underneath keeps it standing on its stone.
static func _trap_model(p: Dictionary) -> Array:
	var v: Array = []
	for j in 3:
		var h := 3 + 3 * j
		ArtVorm.bx(v, -3 + 2 * j, 0, -2, 2, h, 5, HOUT)
		ArtVorm.verf(v, -3 + 2 * j, -2 + 2 * j, h - 1, h - 1, -2, 2, HOUT_L)
		ArtVorm.verf(v, -3 + 2 * j, -2 + 2 * j, 0, h - 2, 2, 2, HOUT_D)
	var getal := int(p.get("getal", -1))
	if getal >= 0:
		var txt := str(getal)
		var dx := float(p.get("dx", 0))
		var w := _getal_breed(txt)
		var x0 := JsGetal.rond(dx - float(w - 1) / 2.0)
		# the mast: out of the treads up to just under the board.  Its lower half
		# stands INSIDE the staircase, where every face of it is culled away.
		var hoog := int(p.get("hoog", TRAP_BORD))
		ArtVorm.bx(v, JsGetal.rond(dx), 0, 0, 1, hoog, 1, HOUT_D)
		_bak_getal(v, txt, dx, hoog, 0)
		# a pink cap over the plate and the flag on top of the mast: this is the
		# target of the turn
		ArtVorm.verf(v, x0 - 1, x0 + w, hoog + 5, hoog + 5, 0, 0, VLAG)
		ArtVorm.bx(v, x0 - 1, hoog + 6, 0, w + 2, 1, 1, VLAG)
	return v

# =================================================================== het decor

## How many stones lie between two plates: every stone carries one in band 3,
## every fourth in band 4/5 (`_steen_getal`).
func _borden_om(band: int) -> int:
	return 1 if Sommen.Hinkel.band_of(band) == 3 else 4

## The right edge of the plate of stone `i`, in voxels, `-INF` if there is no
## such stone.  It reads the stone to ITS left in turn, so a plate that has to
## make way hands that on down the line.
func _bord_rechts(i: int, band: int) -> float:
	if i < 0:
		return -INF
	var st := _steen_plek(i, band)
	var n := int(st["params"]["getal"])
	if n < 0:
		return -INF
	return float(st["x"]) + float(st["params"]["dx"]) \
		+ float(_getal_breed(str(n))) / 2.0 + 1.0

## Where stone `i` stands and what it carries — one record, so the world and the
## test read exactly the same stone.
func _steen_plek(i: int, band: int) -> Dictionary:
	var m := _pad_maat_van(band)
	var b := Sommen.Hinkel.band_of(band)
	var x: float = float(m["eerste"]) + float(m["steek"]) * float(i)
	var n := _steen_getal(i, b)
	return {"x": x, "z": float(m["zSteen"]),
		"params": {"getal": n, "rij": _rij_van_steen(i, b),
			"dx": 0 if n < 0 else _bord_dx(x, str(n),
				_bord_rechts(i - _borden_om(b), b)),
			# the big, darker tick stones keep counting in fives and tens, also
			# where the line only writes out every twentieth
			"groot": _steen_waarde(i, b) % (5 if b == 3 else 10) == 0}}

## And where the little staircase with the target number stands.
func _trap_plek() -> Dictionary:
	var m := _pad_maat()
	var band := int(_s.get("band", 3))
	var doel := int(_s.get("doel", 0))
	var x := _x_op_rij(float(doel), float(m["zTrap"]), band)
	var params := {"getal": doel, "dx": _bord_dx(x, str(doel))}
	if Ui.staand():
		params["hoog"] = TRAP_BORD_STAAND
	return {"x": x, "z": float(m["zTrap"]), "params": params}

## An upright phone: the number boards are voxels, so `Hits` does not know they
## are there and hung the animal's name plate over the number he is aiming at,
## or over a number of the line under his feet.  An empty Control of the size of
## each board keeps its place.
func _houd_borden_vrij() -> void:
	if not Ui.staand():
		return
	var t := _trap_plek()
	_houd_bord_vrij(DOELBORD, str(int(_s["doel"])), t, 0.0, float(TRAP_BORD_STAAND) + 3.0)
	var band := int(_s["band"])
	for i in int(_pad_maat()["stenen"]):
		var st := _steen_plek(i, band)
		if int(st["params"]["getal"]) >= 0:
			_houd_bord_vrij("hk_vrij%d" % i, str(int(st["params"]["getal"])), st, BORD_VOOR, 3.5)

func _houd_bord_vrij(id: String, txt: String, st: Dictionary, voor: float, y: float) -> void:
	var k := float(ctx.wereld.schaal()["k"])
	var breed := float(_getal_breed(txt) + 2)
	var maat := Vector2(breed * 2.0 * k, (8.0 * 2.0 + breed) * k)
	var leeg := Control.new()
	leeg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leeg.custom_minimum_size = maat
	ctx.hotspots.maak({"id": id, "kind": "eigen", "knoop": leeg, "kamer": "tuin",
		"x": float(st["x"]) + voor + float(st["params"]["dx"]), "z": float(st["z"]) + voor,
		"y": y, "maat": maat, "op": "midden", "geen_vlak": true, "vast": true, "prio": 20})

func _zet_decor() -> void:
	var m := _pad_maat()
	var band := int(_s["band"])
	_borden_voor = Ui.staand()
	for i in int(m["stenen"]):
		var st := _steen_plek(i, band)
		var params: Dictionary = st["params"]
		var bord_id := "hk_bord%d" % i
		if _borden_voor and int(params["getal"]) >= 0:
			ctx.wereld.decor("tuin", {"id": bord_id, "model": "hinkel_bord",
				"x": float(st["x"]) + BORD_VOOR + BORD_DIEP,
				"z": float(st["z"]) + BORD_VOOR + BORD_DIEP, "hoog": BORD_DIEP,
				"params": {"getal": params["getal"], "dx": params["dx"]}})
			params["getal"] = -1
			params["dx"] = 0
		else:
			ctx.wereld.decor_weg("tuin", bord_id)
		ctx.wereld.decor("tuin", {
			"id": "hk_steen%d" % i, "model": "hinkel_steen",
			"x": float(st["x"]), "z": float(st["z"]), "params": params})
	# a band with fewer stones never leaves a few of the previous one standing
	for i in range(int(m["stenen"]), STENEN_MAX):
		ctx.wereld.decor_weg("tuin", "hk_steen%d" % i)
	var t := _trap_plek()
	ctx.wereld.decor("tuin", {"id": "hk_trap", "model": "hinkel_trap",
		"x": float(t["x"]), "z": float(t["z"]), "params": t["params"]})

## The phone was turned: the plates go back behind the stones, or in front, and
## what hangs on them is drawn again.
func _op_kader(_rect: Rect2, _schaal: Dictionary) -> void:
	if actief and not _s.is_empty() and _borden_voor != Ui.staand():
		_zet_decor()
		_teken.call_deferred()

# =================================================================== de gast halen

func _op_start_steen() -> bool:
	if _s.is_empty():
		return false
	var g := _gast()
	if g.is_empty():
		return false
	var d = ctx.wereld.dier(str(g["id"]))
	if d == null or d.kamer != "tuin":
		return false
	var m := _pad_maat()
	return absf(d.x - _dier_x(float(int(_s["s"])))) <= 2.5 \
		and absf(d.z - float(m["zDier"])) <= 3.5

## The guest first, then the card (owner, 2026-09-23: "Zorg dat de minigame
## pas begint wanneer het dier er is" — this overrules PLAN N11, where the sum
## stood there at once while the animal was still on his way).  He walks to his
## stone — a guest lying in kamer 1 through the whole hotel, with the hotel's
## "komt eraan" bubble and its `👀 Volg` at the garden door — and nothing of
## the turn is on screen until he stands there: no card, no strip, not the
## number above his head (`_teken`).  There is always exactly ONE wait
## (`_wacht_loopt`); `ctx.wacht_op` sends him again when a journey was
## overtaken by the engine or by another game.
func _haal_gast() -> void:
	if _wacht_loopt or _s.is_empty():
		return
	var g := _gast()
	if g.is_empty():
		return
	var id := str(g["id"])
	var plek := Vector2(_dier_x(float(int(_s["s"]))), float(_pad_maat()["zDier"]))
	_wacht_loopt = true
	if not ctx.is_er(id, plek, STEEN_MARGE):
		_teken()                         # the old card goes while he walks
	var er: bool = await ctx.wacht_op(id, plek, {"tempo": 1.4, "marge": STEEN_MARGE})
	_wacht_loopt = false
	if not actief or _s.is_empty():
		return
	if not er:
		ctx.sluit.call_deferred()        # the hopper is gone
		return
	if str(_s.get("fase", "")) == "hop":
		_s["fase"] = "sprong"            # a series that never set off: ask again
		_s["sprong"] = 0
	_teken()

## A walk nobody waits for.  `World.loop_naar` is awaitable; this void wrapper
## is the shape `games/_voorbeeld/spel.gd` uses to fire one and forget it.
func _loop_los(id: String, x: float, z: float, o: Dictionary) -> void:
	await ctx.wereld.loop_naar(id, x, z, o)

# =================================================================== de anderen

## The garden has wander places right on the hinkel strip: a guest standing
## there stands over the number plates and over the staircase, and then the
## number line cannot be read.  Everyone who is not playing is sent to the grass
## IN FRONT of the strip with `na: "wacht"`, so he does not wander back.
func _op_strook(d) -> bool:
	if d == null or d.kamer != "tuin":
		return false
	var z := _zone()
	return d.x > float(z["x0"]) - 10.0 and d.x < float(z["x1"]) + 10.0 \
		and d.z > float(z["z0"]) - 7.0 and d.z < float(z["z1"]) + 7.0

## The free cells on the grass in front of the strip, left to right.
func _gras_plekken() -> Array:
	var r = Rooms.get_kamer("tuin")
	if r == null:
		return []
	var z := _zone()
	var uit: Array = []
	for v in r.vrij:
		if float(v["z"]) < float(z["z1"]) + 10.0:
			continue                    # still too close to the path
		uit.append(v)
	uit.sort_custom(func(a, b) -> bool:
		return (float(a["x"]) - float(a["z"])) < (float(b["x"]) - float(b["z"])))
	return uit

func _houd_vrij() -> void:
	var vrij := _gras_plekken()
	if vrij.is_empty():
		return
	var i := 0
	for g in State.s["gasten"]:
		var id := str(g.get("id", ""))
		if id == str(_s.get("gast", "")):
			continue
		if not _op_strook(ctx.wereld.dier(id)):
			continue
		var v: Dictionary = vrij[i % vrij.size()]
		i += 1
		if not _opzij.has(id):
			_opzij.append(id)
		_loop_los(id, float(v["x"]), float(v["z"]), {"na": "wacht"})

func _houd_vrij_lus() -> void:
	while actief and not _s.is_empty() and str(_s.get("fase", "")) != "af":
		_houd_vrij()
		_houd_hinkelaar()
		if not await na(VRIJ_S):
			break

## Is one of the two questions open (the hop size or the count)?
func _vraag_open() -> bool:
	var fase := str(_s.get("fase", ""))
	return fase == "sprong" or fase == "aantal"

## While a question is open the hopper stays on his stone: waiting there, his
## wait is renewed (a `wacht` that runs out lets an animal wander off); found
## somewhere else, he is fetched back (`_teken` → `_haal_gast`).
func _houd_hinkelaar() -> void:
	if _s.is_empty() or not _vraag_open() or _wacht_loopt:
		return
	var g := _gast()
	if g.is_empty():
		return
	if not _op_start_steen():
		_teken()
		return
	var d = ctx.wereld.dier(str(g["id"]))
	if d != null and str(d.staat) == "wacht":
		ctx.wereld.blijf(str(g["id"]), "wacht")

## `stop()` gives them their own way back.
func _laat_los() -> void:
	for id in _opzij:
		ctx.wereld.pose(id, "rust")
	_opzij.clear()

# =================================================================== tekenen

func _afstand() -> int:
	return absi(int(_s["doel"]) - int(_s["s"]))

func _richting() -> int:
	return 1 if int(_s["doel"]) >= int(_s["s"]) else -1

## Does this turn's strip follow rule 2 (2026-12-11, ONE size that fits)?  A
## stand without `strook` comes from an older save and keeps its old strip;
## band 3 (below the hotel's floor) keeps the old strip too.
func _regel_twee() -> bool:
	return int(_s.get("strook", 1)) >= 2 and int(_s["band"]) >= 4

## The sizes that land EXACTLY on the staircase and stand on the strip.
func _maten() -> Array[int]:
	if _regel_twee():
		var een: Array[int] = [sprong_een(int(_s["s"]), int(_s["doel"]), int(_s["band"]),
			_sprong_zaad())]
		return een
	return sprong_passend(_afstand(), int(_s["band"]))

## The whole hop-size strip: the fitting sizes and the ones that do not fit.
func _strook_maten() -> Array[int]:
	if _regel_twee():
		return sprong_strook(int(_s["s"]), int(_s["doel"]), int(_s["band"]), _sprong_zaad())
	return sprong_keuzes(_afstand(), int(_s["band"]), _sprong_zaad())

func _sprong_zaad() -> int:
	return int(_s["s"]) + int(_s["dag"]) + int(_s["band"])

## Does a hop of `k` land exactly on the target, in one to ten hops?
static func sprong_past(afst: int, k: int) -> bool:
	if k < 1 or afst < 1 or afst % k != 0:
		return false
	@warning_ignore("integer_division")
	var n := afst / k
	return n >= 1 and n <= Sommen.Hinkel.MAX_HOP

## The fitting sizes of the strip (wave 2, 2026-10-08): `Sommen.Hinkel.maten`
## (at most three, first/middle/last), one fewer when a size that does not fit
## stands beside them, so the strip keeps exactly as many buttons as it always
## had (one more covered the number line on a 740 x 360 phone): three stay the
## first and the last, two stay the larger one — a hop of 1 always fits, so
## keeping it would make the answer "1" every time.
static func sprong_passend(afst: int, band: int) -> Array[int]:
	var uit: Array[int] = []
	for k in Sommen.Hinkel.maten(afst, band):
		if sprong_past(afst, int(k)):
			uit.append(int(k))
	if uit.is_empty():
		uit = Sommen.Hinkel.maten(afst, band)       # never an empty strip
	if _sprong_mis(afst, band).is_empty():
		return uit
	if uit.size() > 2:
		var twee: Array[int] = [uit[0], uit[uit.size() - 1]]
		uit = twee
	elif uit.size() == 2:
		var een: Array[int] = [uit[1]]
		uit = een
	return uit

## The sizes that do NOT divide the distance: the band's own sizes first, and
## for groep 3/4 (whose own sizes all divide some distances) the tables of 3
## and 4 that groep 4 knows (IDEAS.md) — band 4 has 3 and 4 among its own
## sizes since 2026-11-15, so there the fallback is rare.  Never a size that divides the
## distance but needs more than ten hops — that one is not wrong, so it is
## simply not offered.
static func _sprong_mis(afst: int, band: int) -> Array[int]:
	var b := Sommen.Hinkel.band_of(band)
	var uit: Array[int] = []
	for k in Sommen.Hinkel.BAND[b]["sprongen"]:
		if afst % int(k) != 0:
			uit.append(int(k))
	if uit.is_empty() and b >= 4:
		for k in [3, 4]:
			if afst % k != 0:
				uit.append(k)
	return uit

## The hop-size strip: the fitting sizes plus one that does not fit, in
## counting order — as many buttons as always.  Which non-fitting one is fixed
## by `zaad` (start stone, day and band), so the same question always shows the
## same strip.
static func sprong_keuzes(afst: int, band: int, zaad: int) -> Array[int]:
	var uit: Array[int] = sprong_passend(afst, band)
	var mis := _sprong_mis(afst, band)
	if not mis.is_empty() and uit.size() < 4:
		var k := mis[posmod(zaad, mis.size())]
		if not uit.has(k):
			uit.append(k)
	uit.sort()
	return uit

## RULE 2 (2026-12-11; blind tapping on rule 1 was 50–67 % right, the audit of
## that day): the ONE size on the strip that lands exactly on the staircase.
## A table 3, 4, 6, 7, 8 or 9 that fits in two to ten hops; never 5 — the
## stones lie five apart, so 5 fits nearly every distance and would give the
## answer away — nor a single hop, while anything else fits.  Groep 5 (band 5)
## takes a size of the tables 6–9 whenever one fits; otherwise `zaad` (start
## stone, day, band) picks one, so the same question always has the same answer.
## Fix-ronde 2026-12-13: first a size that can stand on the place `zaad` wants
## (`sprong_plek`: lowest, middle, highest — `_sprong_slips` puts it there),
## and for that 10 too when it takes three hops or more (30, 40, 50): with the
## tables alone a short distance always had its right size low and "tap the
## lowest" was right 48 % of the time in groep 4.  2 and 10 otherwise only when
## no table in between fits (a distance of 10 only fits 2).
static func sprong_een(s: int, doel: int, band: int, zaad: int) -> int:
	var afst := absi(doel - s)
	var kan: Array[int] = []
	for k in range(3, MAAT_MAX):
		if k != 5 and k != afst and sprong_past(afst, k):
			kan.append(k)
	var rand: Array[int] = []
	var rand_drie: Array[int] = []                 # 2 or 10 in three hops or more
	for k in [MAAT_MIN, MAAT_MAX]:
		if k != afst and sprong_past(afst, k):
			rand.append(k)
			if afst >= 3 * k:
				rand_drie.append(k)
	var groot: Array[int] = []
	if Sommen.Hinkel.band_of(band) >= 5:
		for k in kan:
			if k >= 6 and k <= 9:
				groot.append(k)
	var plek := sprong_plek(zaad)
	for lijst in [groot, kan, rand_drie]:
		var op_plek: Array[int] = []
		for k in lijst:
			if _kan_op_plek(afst, int(k), plek):
				op_plek.append(int(k))
		if not op_plek.is_empty():
			return op_plek[posmod(zaad, op_plek.size())]
	if not groot.is_empty():
		return groot[posmod(zaad, groot.size())]
	if kan.is_empty():
		kan = rand
	if kan.is_empty():
		for k in range(MAAT_MIN, MAAT_MAX + 1):
			if sprong_past(afst, k):
				kan.append(k)
	if kan.is_empty():
		return sprong_passend(afst, band)[0]          # never an empty strip
	return kan[posmod(zaad, kan.size())]

## Where `zaad` wants the right size: how many of the two wrong sizes lie below
## it (0 = it is the lowest button).  The middle and the highest place come up
## more often than the lowest: a distance of 10 only fits 2 and a distance of
## 15 only 3, so those always stand low — over N = 1 … 8 and sixty days every
## place still holds the right size 10 … 45 % of the time (`test_hinkel.gd`).
static func sprong_plek(zaad: int) -> int:
	return int(PLEKKEN[posmod(zaad, PLEKKEN.size())])

const PLEKKEN := [0, 1, 2, 2, 1, 2]

## Can `goed` stand on place `plek` (0 = lowest of three) between two sizes
## 2..10 that do not divide the distance?
static func _kan_op_plek(afst: int, goed: int, plek: int) -> bool:
	var onder := 0
	var boven := 0
	for k in range(MAAT_MIN, MAAT_MAX + 1):
		if k != goed and afst % k != 0:
			if k < goed:
				onder += 1
			else:
				boven += 1
	return onder >= plek and boven >= 2 - plek

## The two sizes beside it, both classic slips that do NOT divide the distance
## (never one that divides it in more than ten hops: that one is not wrong):
## first a size whose table holds the TARGET ("45 is in de tafel van 9") —
## counting from 0 instead of from the start stone — then 2 and 10, then a
## neighbour of the right size (one more, one less), then the nearest others.
## Of all pairs the one is taken that puts the right size where `zaad` wants it
## (`sprong_plek`, or the nearest place it can reach) AND gives the strip the
## even/odd mix `zaad` wants (`SOORT`: how many of the two slips differ from the
## right size in even/odd), the classic slips first — so neither the place nor
## "the only odd one" gives it away (fix-ronde 2026-12-13: on the old pairs the
## right size was the only odd button whenever the distance ended in 5, 100 %).
## Both slips of the other kind only for an even distance with an odd right
## size (30 → 3): for a distance that ends in 5 the right size is odd, and for
## an even right size the distance is even, so there "the only odd one" or
## "the only even one" would be a rule again.
static func _sprong_slips(s: int, doel: int, goed: int, zaad: int) -> Array[int]:
	var afst := absi(doel - s)
	var mag: Array[int] = []
	for k in range(MAAT_MIN, MAAT_MAX + 1):
		if k != goed and afst % k != 0:
			mag.append(k)
	if mag.size() <= 2:
		return mag
	var tafel: Array[int] = []
	for k in mag:
		@warning_ignore("integer_division")
		if doel % k == 0 and doel / k <= MAAT_MAX:
			tafel.append(k)
	var plek := sprong_plek(zaad)
	for d in [0, 1, -1, 2, -2]:
		if plek + d >= 0 and plek + d <= 2 and _kan_op_plek(afst, goed, plek + d):
			plek += d
			break
	@warning_ignore("integer_division")
	var soort: int = SOORT[posmod(zaad / PLEKKEN.size(), SOORT.size())]
	if soort == 2 and (afst % 2 == 1 or goed % 2 == 0):
		soort = 1
	# with one slip of each kind: is the slip of the right size's kind below
	# it or above it?  Both, in turn — else "leave out the odd one out and tap
	# the lower of the two" would be the rule (71 % in groep 4 without this)
	@warning_ignore("integer_division")
	var gelijke_onder := posmod(zaad / (PLEKKEN.size() * SOORT.size()), 2) == 0
	var beste: Array[int] = [mag[0], mag[1]]
	var beste_kost := INF
	for i in mag.size():
		for j in range(i + 1, mag.size()):
			var a := mag[i]
			var b := mag[j]
			var onder := (1 if a < goed else 0) + (1 if b < goed else 0)
			var anders := (1 if a % 2 != goed % 2 else 0) + (1 if b % 2 != goed % 2 else 0)
			var kost := 0.0
			if onder != plek:
				kost += 100.0
			if anders != soort:
				kost += 10.0
			elif anders == 1:
				var gelijk := a if a % 2 == goed % 2 else b
				if (gelijk < goed) != gelijke_onder:
					kost += 10.0
			if not tafel.is_empty() and not (tafel.has(a) or tafel.has(b)):
				kost += 5.0
			kost += _slip_kost(a, goed, tafel) + _slip_kost(b, goed, tafel)
			if kost < beste_kost:
				beste_kost = kost
				beste = [a, b]
	return beste

## How many of the two slips differ from the right size in even/odd, per
## `zaad`: both (twice as often) or one — never none: a strip of three alike
## pushed the classic slip of the target's table off the strip too often.
const SOORT := [2, 1, 2]

## How far a slip is from the classic ones: the target's table first, then 2
## and 10 (they answer a distance of 10 and of 50, so they must be seen wrong
## too), then a neighbour, then by distance (never more than 2: the place and
## the even/odd mix above go first).
static func _slip_kost(k: int, goed: int, tafel: Array[int]) -> float:
	if tafel.has(k):
		return 0.0
	if k == MAAT_MIN or k == MAAT_MAX:
		return 0.25
	if absi(k - goed) == 1:
		return 0.5
	return minf(2.0, 0.25 * float(absi(k - goed)))

## Rule 2's whole strip: the one fitting size and its two slips, in counting
## order — three buttons, as many as rule 1 had at most.
static func sprong_strook(s: int, doel: int, band: int, zaad: int) -> Array[int]:
	var goed := sprong_een(s, doel, band, zaad)
	var uit: Array[int] = [goed]
	uit.append_array(_sprong_slips(s, doel, goed, zaad))
	uit.sort()
	return uit

func _aantal_goed(k: int) -> int:
	@warning_ignore("integer_division")
	return _afstand() / maxi(1, k)

func _som_regel() -> String:
	return "van %d naar %d" % [int(_s["s"]), int(_s["doel"])]

## A frame under 360 units: there the card is 170 units wide and every sentence
## wraps, so one short line counts for more than a whole sentence (HOTEL.md §9:
## "het dier blijft zichtbaar" beats "de zin op één regel").  This is the port's
## one central breakpoint (`Ui.smal()`), which replaces hinkel's own 320 px
## threshold — architecture.md §1.2 drops the per-game width thresholds.
##
## An upright phone writes its sentences over the whole panel, so there both fit —
## and without the first one "Boef springt 7 per keer" stood nowhere.
func _krap() -> bool:
	return Ui.smal() and not Ui.staand()

## The sentences above the sum: one plain sentence, <= 8 words and <= 40
## characters, and at most one short second line (games-b.md §3.9, verbatim).
func _zinnen() -> Dictionary:
	var g := _gast()
	var nm := _naam()
	var k := _krap()
	var fase := str(_s["fase"])
	if fase == "af":
		return {"icoon": "✅", "zin": ["Precies op de trap!"]}
	# no "komt eraan" card: while he walks to his stone the game draws nothing
	# and the hotel's own bubble says who is coming (owner, 2026-09-23)
	if fase == "hop":
		return {"icoon": _ico(g), "zin": ["Tel maar mee"] if k
			else ["%s hinkelt" % nm, "Tel maar mee"]}
	if fase == "aantal":
		return {"icoon": "🪨", "zin": ["Hoeveel sprongen?"] if k
			else ["%s springt %d%s" % [nm, int(_s["sprong"]),
					" terug" if _richting() < 0 else " per keer"],
				"Hoeveel sprongen?"]}
	# after a wrong landing too: the same question from where he stands, and
	# nothing about being short or too far (owner, 2026-09-24: no help after a
	# miss)
	# the second line asks what to do (owner, 2026-12-06: "het is niet
	# duidelijk wat je precies moet doen in een som"): the jump that lands
	# exactly on the stairs, not just any jump
	return {"icoon": _ico(g), "zin": [T_WELKE % int(_s["doel"])] if k
		else ["%s staat op %d, trap bij %d" % [nm, int(_s["s"]), int(_s["doel"])],
			T_WELKE % int(_s["doel"])]}

## Half the card, and the strip that hangs under it — the block the aim point
## has to leave room for on both sides.
const KAART_HALF := 60.0

## The frame lies down: the card goes beside the path, not under it.
func _liggend() -> bool:
	var f: Rect2 = ctx.wereld.kader_rect()
	return f.size.x / maxf(1.0, f.size.y) > 1.15

## The world point that projects onto this point of the frame (the inverse of
## `World.mik_punt`, at height 0).  `x − z` and `x + z` are exactly what the
## isometry uses, so one division per axis gives the voxel back.
func _plek_op_scherm(px: float, py: float) -> Dictionary:
	var nul: Vector2 = ctx.wereld.mik_punt(0.0, 0.0, 0.0)
	var sc: Dictionary = ctx.wereld.schaal()
	var u := (px - nul.x) / maxf(0.01, float(sc["pxPerVoxelX"]))
	var d := (py - nul.y) / maxf(0.01, float(sc["pxPerVoxelY"]))
	return {"kamer": "tuin", "x": (d + u) / 2.0, "z": (d - u) / 2.0, "y": 0.0}

## Where the card hangs (games-b.md §3.7).  Standing it lies on the grass IN
## FRONT of the stones, under the last stone and under the animal's paws; lying
## down it lies BESIDE them, its right edge clear of the animal.
##
## The HTML reached that by drawing the card, reading the DOM back and shifting
## it, up to four rounds per step (`kaartPast`).  Here `World.mik_punt()` and
## `World.vlak_van()` are exact BEFORE the first draw, so the same two rules are
## one calculation: aim at the screen point the card should have and hand that
## point back to the world (architecture.md §1.2).  The frame's own middle is
## the vertical target in landscape, so the choice strip has room under the card
## AND above it; `Hits` does the rest (§4.3), and this game therefore needs no
## resize listener at all.
func _kaart_plek() -> Dictionary:
	var m := _pad_maat()
	var band := int(_s.get("band", 3))
	var f: Rect2 = ctx.wereld.kader_rect()
	var midden: Vector2 = ctx.wereld.mik_punt(
		(float(m["eerste"]) + float(m["laatste"])) / 2.0, float(m["zSteen"]), 0.0)
	if _liggend():
		# beside the path: the whole block keeps 26 css-px between its right edge
		# and the first stone, halfway up the frame so the strip has room under
		# the card AND above it
		var eerste: Rect2 = ctx.wereld.vlak_van("hinkel_steen", float(m["eerste"]),
			float(m["zSteen"]), 0.0, {"getal": 0, "rij": 0, "dx": 0, "groot": true})
		var links: float = eerste.position.x if eerste.size.x > 0.0 \
			else ctx.wereld.mik_punt(float(m["eerste"]), float(m["zSteen"]), 0.0).x
		var half := float(UiSomkaart.BREED_KLEIN if Ui.smal() else UiSomkaart.BREED) * 0.5
		return _plek_op_scherm(links - 26.0 - half, f.size.y * 0.5)
	# under the path: below the last stone AND below the animal's paws
	var laatste: Rect2 = ctx.wereld.vlak_van("hinkel_steen", float(m["laatste"]),
		float(m["zSteen"]), 0.0, {"getal": -1, "rij": 0, "dx": 0,
			"groot": band != 3})
	var onder := laatste.end.y + 16.0 if laatste.size.y > 0.0 \
		else midden.y + 16.0
	var dier := _kaart_vlak()
	if dier.size.y > 0.0:
		onder = maxf(onder, dier.end.y + 8.0)
	return _plek_op_scherm(midden.x, onder + KAART_HALF)

## The rectangle the card has to stay clear of: the guest, plus the room the
## choice strip needs UNDER the card (the strip is glued `KLEEF` units below it).
##
## This is what replaces `kaartPast` (games-b.md §3.7).  The HTML drew the card,
## read the DOM back, shifted it and repeated that up to four times per step;
## here `World.vlak_van_dier()` is exact and synchronous before the first draw,
## and `Hits` lifts a fixed card off its own object in whole bands — so the card
## AND its strip are clear of the animal by construction, in one pass
## (architecture.md §1.2, §4.3).
func _kaart_vlak() -> Rect2:
	var g := _gast()
	if g.is_empty():
		return Rect2()
	var d = ctx.wereld.dier(str(g["id"]))
	if d == null or d.kamer != "tuin":
		return Rect2()
	var r: Rect2 = ctx.wereld.vlak_van_dier(str(g["id"]))
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return Rect2()
	# Lying down the card stands BESIDE the path (`_kaart_plek`), never over the
	# animal, so no strip has to fit between the two: the animal alone.  The
	# extra room over his head closed off the place ABOVE the card, the one
	# place where the strip of band 4 (2026-11-15, "🪨 sprong 10": wider than the
	# room left of the path) clears the stones when other guests wait on the
	# grass under the card — on a 740 × 360 phone it landed on the number line.
	if _liggend():
		return r
	var strook := float(Ui.tap_maat()) + 12.0 + float(Hits.KLEEF)
	return Rect2(r.position - Vector2(0.0, strook), r.size + Vector2(0.0, strook))

## Where the guest's own number hangs: it walks with him, in his room.
func _volg_dier(id: String, hoog: float, terug := 0.0) -> Callable:
	return func() -> Dictionary:
		var d = World.dier(id)
		if d == null:
			return {}
		return {"x": d.x - terug, "z": d.z + terug, "y": hoog, "kamer": d.kamer,
			"vlak": World.vlak_van_dier(id), "d": d.x + d.z + 0.6}

## The guest's number, big and readable above his head: while he is hopping that
## chip counts along (1 … 2 … 3), afterwards it shows the number of the stone he
## stands on.  The TARGET number is no chip but sits in the model of the
## staircase, so the two numbers can never land on each other.
func _zet_gast_getal(n: int, titel: String) -> void:
	var g := _gast()
	if g.is_empty():
		return
	var id := str(g["id"])
	var d = ctx.wereld.dier(id)
	ctx.ui.getal_tag({"x": d.x if d != null else 0.0, "z": d.z if d != null else 0.0},
		n, {"id": "hk_gast", "kamer": "tuin", "y": 30, "prio": 10,
			"titel": titel, "volg": _volg_dier(id, 30.0,
				TAG_TERUG * float(_richting()) if Ui.staand() else 0.0)})

func _teken_cijfers() -> void:
	var g := _gast()
	if g.is_empty():
		return
	# At the end he stands ON the staircase and the target board rises right
	# behind his head: a chip there lands on the very number he was aiming at.
	# The board says it (that is why `hinkel_trap` carries the number at all), the
	# card says it and the star bubble says it — the chip has counted its hops.
	if str(_s["fase"]) == "af":
		return
	if str(_s["fase"]) == "hop":
		var t := int(_s["tel"])
		_zet_gast_getal(t, "sprong %d" % t)
	else:
		var n := int(_s["s"])
		_zet_gast_getal(n, "%s staat op %d" % [str(g.get("naam", "")), n])

func _teken_kaart() -> void:
	var z := _zinnen()
	var plek := _kaart_plek()
	var fase := str(_s["fase"])
	var keuzes: Array = []
	if _op_start_steen() and fase == "sprong":
		var terug := _richting() < 0
		for k in _strook_maten():
			var kk := int(k)
			keuzes.append({"id": "k%d" % kk, "icoon": "🪨",
				"tekst": ("terug %d" % kk) if terug else ("sprong %d" % kk),
				"kies": func(_id) -> void: _kies_sprong(kk)})
	elif _op_start_steen() and fase == "aantal":
		var zaad := int(_s["s"]) + int(_s["dag"]) + int(_s["pogingen"])
		for n in Sommen.Hinkel.keuze_getallen(_aantal_goed(int(_s["sprong"])), zaad):
			var nn := int(n)
			keuzes.append({"id": "n%d" % nn, "icoon": "🪨", "tekst": "%d keer" % nn,
				"kies": func(_id) -> void: _antwoord(nn)})
	var zin: Array = z["zin"]
	var o := {
		"id": "hk_som", "kamer": "tuin", "hoog": plek["y"], "icoon": str(z["icoon"]),
		"regel": str(zin[0]), "pad": false, "klas": "af" if fase == "af" else "",
		"keuze_titel": "hoeveel sprongen?" if fase == "aantal" else "kies je sprong",
		"vlak": _kaart_vlak(),
	}
	if zin.size() > 1:
		o["regel2"] = str(zin[1])
	if not keuzes.is_empty():
		o["keuzes"] = keuzes
		# both strips are graded questions: their taps are maths (wave-2 R4)
		o["reken"] = true
		if fase == "aantal":
			# how many hops is a number: written or said where the board has
			# room (`Ui.somkaart`, `schrijf`); the same judge as the buttons
			o["schrijf"] = {"goed": _aantal_goed(int(_s["sprong"])),
				"kies": func(n: int, _k) -> void: _antwoord(n)}
	# At the end there is no sum any more: "van 7 naar 7" is an empty statement,
	# and the card carries only "✅ Precies op de trap!" with a tick.
	_kaart = ctx.ui.somkaart(plek, "" if fase == "af" else _som_regel(), o)
	if fase == "af":
		_kaart.klaar()

func _teken() -> void:
	if not actief or _s.is_empty():
		return
	# a question needs its hopper on his stone (the strip only stands there
	# then): a sulk or a long wait that ran out lets an animal wander off, and
	# then he is fetched back and the card comes again when he stands there —
	# never a card without its strip, never a child stuck (wave 2)
	if _vraag_open() and not _wacht_loopt and not _gast().is_empty() \
			and not _op_start_steen():
		_haal_gast()
		return
	ctx.hotspots.wis_alles()
	# nothing of the turn while he walks to his stone (`_haal_gast`)
	if _wacht_loopt:
		ctx.wereld.vuil()
		return
	_houd_borden_vrij()
	_teken_cijfers()
	_teken_kaart()
	ctx.wereld.vuil()
	if OS.has_feature("web"):
		_meld_probe()

## One machine-readable line per redraw, for the browser probe — the same kind
## of line `res://games/_voorbeeld/spel.gd` prints, and the only way a driver
## outside the engine can see which button is which.  The card and its strip are
## placed on the NEXT drawn frame, so the report waits a tick.  Web only: the
## headless suite reads the same facts straight off the objects.
func _meld_probe() -> void:
	if not await na(0.25) or _s.is_empty():
		return
	print("[probe] hk fase=", _s["fase"], " s=", _s["s"], " doel=", _s["doel"],
		" sprong=", _s["sprong"], " band=", _s["band"], " missers=", _s["missers"],
		" ster=", _s["ster"], " opsteen=", _op_start_steen())
	var kaart := Hits.spot("hk_som")
	if kaart != null and is_instance_valid(kaart.knoop):
		print("[probe] hk kaart=", (kaart.knoop as Control).get_global_rect(),
			" dekking=", "%.2f" % Hits.dekking("hk_som"))
	var strook := Hits.spot("hk_som_keuzes")
	if strook != null and is_instance_valid(strook.knoop):
		var rij: Node = strook.knoop.get_node_or_null("Rij")
		if rij != null:
			for b in rij.get_children():
				print("[probe] hk keuze ", b.name, "=", (b as Control).get_global_rect())

# =================================================================== spelen

## The hop size is a real question since 2026-10-08: a size that does not land
## on the staircase is a miss — he is disappointed and the same strip stays —
## and only a fitting size opens the count question.
func _kies_sprong(k: int) -> void:
	if _s.is_empty() or str(_s.get("fase", "")) != "sprong":
		return
	if not sprong_past(_afstand(), k):
		_mis("sprong", k)
		return
	_s["mis"] = 0
	ctx.reken_goed()
	_s["sprong"] = k
	_s["n"] = _aantal_goed(k)
	_s["fase"] = "aantal"
	# `Snd.tik()` already sounded: every choice button of the strip plays it
	# (ui/keuzestrook.gd), so calling it again would be two ticks on one tap.
	State.bewaar()
	_teken()

func _antwoord(n: int) -> void:
	if _s.is_empty() or str(_s.get("fase", "")) != "aantal" or n < 1:
		return
	# The strip only stands there once the guest is on his stone; through the
	# test hook an answer can still arrive early.  Then we fetch him first and
	# the same question comes back when he is there (nothing counts, nothing
	# is lost).
	if not _op_start_steen():
		_haal_gast()
		return
	var goed := _aantal_goed(int(_s["sprong"]))
	if n != goed:
		# a wrong count is no longer hopped (owner, 2026-10-08: "het moet niet
		# mogelijk zijn om rekenen over te slaan"): he stays on his stone and
		# the same card stays — `pogingen` does not move, so neither does the
		# order of its four counts
		_mis("aantal", n)
		return
	_s["pogingen"] = int(_s["pogingen"]) + 1
	_s["mis"] = 0
	ctx.reken_goed()
	ctx.state.tel(int(_s["missers"]) == 0, Time.get_ticks_msec() - _t0)
	_hop(n)

## A wrong hop size or a wrong count: counted, saved, and the animal of the
## turn is disappointed beside the same card (`Ui.misser`).  Nothing moves and
## nothing helps.  `mis` counts the misses on the question that is open now.
func _mis(vraag: String, n: int) -> void:
	_s["missers"] = int(_s["missers"]) + 1
	_s["mis"] = int(_s.get("mis", 0)) + 1
	State.bewaar()
	print("[probe] hk mis vraag=", vraag, " n=", n, " missers=", _s["missers"])
	var g := _gast()
	ctx.ui.misser(_kaart, "" if g.is_empty() else str(g["id"]))
	if g.is_empty():
		return
	# the sulk (`Ui.SIP_TIKKEN`, 2 s) must not run out on the stone — a pose
	# that runs out lets him wander off: waiting again just before it does
	_mis_nr += 1
	var mijn := _mis_nr
	if not await na(1.4):
		return
	if mijn != _mis_nr or _s.is_empty() or not _vraag_open() or _wacht_loopt:
		return
	if _op_start_steen():
		ctx.wereld.blijf(str(g["id"]), "wacht")

## The animal hops stone by stone; every landing counts on its own tag and
## sounds `hup`.
func _hop(aantal: int) -> void:
	var g := _gast()
	if g.is_empty():
		return
	if not _op_start_steen():
		_haal_gast()
		return
	var id := str(g["id"])
	var m := _pad_maat()
	var r := _richting()
	var sprong := maxi(1, int(_s["sprong"]))
	var s0 := int(_s["s"])
	# never hop off the line: at most to 0 or to the last stone
	@warning_ignore("integer_division")
	var maxh := (int(_s["E"]) - s0) / sprong if r > 0 else s0 / sprong
	var hops := maxi(0, mini(aantal, maxh))
	if hops == 0:
		ctx.snd.zacht()                 # there is no stone to go to
		ctx.ui.misser(_kaart, id)       # he is disappointed; no counting line
		return
	var punten: Array = []
	for i in range(1, hops + 1):
		punten.append(Vector2(_dier_x(float(s0 + r * sprong * i)), float(m["zDier"])))
	_s["fase"] = "hop"
	_s["hops"] = hops
	_s["tel"] = 0
	State.bewaar()
	_teken()
	_hop_nr += 1
	var mijn := _hop_nr
	var eind := s0 + r * sprong * hops
	# one last correction before the series: he is in the garden, but perhaps a
	# few voxels beside his stone
	if not await _loop_eerst(id, mijn):
		return
	var per := func(i: int, _punt) -> void:
		if not actief or _s.is_empty() or mijn != _hop_nr:
			return
		_s["tel"] = i + 1
		ctx.snd.hup()
		_zet_gast_getal(i + 1, "sprong %d" % (i + 1))
	var gehaald: bool = await ctx.wereld.stappen(id, punten,
		{"pose": "spring", "tempo": 1.25, "per_stap": per})
	if not actief or _s.is_empty() or mijn != _hop_nr:
		return
	if not gehaald:
		_s["fase"] = "sprong"           # overtaken: ask the hop size again
		_s["sprong"] = 0
		_teken()
		return
	_geland(eind)

func _loop_eerst(id: String, mijn: int) -> bool:
	var m := _pad_maat()
	var d = ctx.wereld.dier(id)
	if d == null or d.kamer != "tuin":
		_haal_gast()
		return false
	var doel_x := _dier_x(float(int(_s["s"])))
	if absf(d.x - doel_x) <= 2.5 and absf(d.z - float(m["zDier"])) <= 3.5:
		return true
	await ctx.wereld.loop_naar(id, doel_x, float(m["zDier"]), {"tempo": 1.4})
	return actief and not _s.is_empty() and mijn == _hop_nr

func _geland(pos: int) -> void:
	var doel := int(_s["doel"])
	_s["s"] = pos
	_s["tel"] = 0
	if pos == doel:
		_gelukt()
		return
	_s["sprong"] = 0
	_s["fase"] = "sprong"
	_s["melding"] = ""
	ctx.snd.zacht()
	State.bewaar()
	_teken()
	# never a cross (HOTEL.md §9) and never a hint either (owner, 2026-09-24):
	# the animal is disappointed, and the new card waits out his sulk
	var g := _gast()
	if not g.is_empty():
		ctx.ui.misser(_kaart, str(g["id"]))

func _gelukt() -> void:
	var g := _gast()
	_s["fase"] = "af"
	_s["sprong"] = 0
	ctx.snd.ja()
	_teken()
	if int(_s["ster"]) == 0:
		_s["ster"] = 1
		ctx.taak_klaar("hinkel", {"sterren": 1})
	if not g.is_empty() and str(g.get("behoefte", "")) == "spelen" \
			and not bool(g.get("blij", false)):
		ctx.wereld.behoefte_klaar(str(g["id"]), "spelen")
		_s["wens"] = 1
	State.bewaar()
	Hotel.render()
	_sluit_straks()
	if g.is_empty():
		return
	# The animal hops ONTO the staircase (a greater depth than the staircase
	# itself, so it is drawn in front of it and stands on top) and dances there.
	var id := str(g["id"])
	var m := _pad_maat()
	var doel := int(_s["doel"])
	_hop_nr += 1
	var mijn := _hop_nr
	var per := func(_i, _punt) -> void: ctx.snd.hup()
	var gehaald: bool = await ctx.wereld.stappen(id,
		[Vector2(_x_op_rij(float(doel), float(m["zTop"]), int(_s["band"])) + 1.0,
			float(m["zTop"]))],
		{"pose": "spring", "tempo": 1.1, "per_stap": per})
	if not actief or _s.is_empty() or mijn != _hop_nr:
		return
	if gehaald:
		ctx.wereld.pose(id, "blij", 60)
	ctx.snd.hoera()
	var d = ctx.wereld.dier(id)
	var wolk := {"id": "hk_goed", "kamer": "tuin", "icoon": "⭐",
		"tekst": "op de trap", "klas": "goed", "hoog": 52.0, "prio": 12,
		"x": d.x if d != null else 0.0, "z": d.z if d != null else 0.0,
		"volg": _volg_dier(id, 52.0)}
	if Ui.staand():
		wolk["op"] = "midden"
		wolk["volg"] = _volg_goed(id)
	ctx.ui.wolk(wolk)

## An upright phone: at the top of the room, on the side the animal is not on.
## Over his head there is no room beside the target board, and the band grid
## hung it at the foot of the room, under the toast of a new sticker.
func _volg_goed(id: String) -> Callable:
	return func() -> Dictionary:
		var deel := Ui.kamer_deel().size
		var maat := Vector2(130.0, 52.0)
		var s := Hits.spot("hk_goed")
		if s != null and is_instance_valid(s.knoop):
			maat = s.knoop.call("inhoud_maat")
		var dier := World.vlak_van_dier(id)
		var x := maat.x * 0.5 + float(Hits.RAND)
		if dier.get_center().x < deel.x * 0.5:
			x = deel.x - x
		var plek := _plek_op_scherm(x, maat.y * 0.5 + float(Hits.RAND))
		plek["vlak"] = dier
		return plek

func _sluit_straks() -> void:
	if not await na(EIND_S):
		return
	if _s.is_empty() or str(_s.get("fase", "")) != "af":
		return
	ctx.data().erase("stand")
	_s = {}
	ctx.sluit()

# =================================================================== testhaken
##
## The headless suite drives a turn through the ctx and the choice strip, never
## through these; they only let a test READ the turn and the measurements it
## cannot see from outside (games-b.md §3, "haakjes voor de speeltest").

func proef_stand() -> Dictionary:
	return _s.duplicate(true)

func proef_maten() -> Array[int]:
	return _maten() if not _s.is_empty() else [] as Array[int]

## The whole hop-size strip (fitting and not fitting), as the child sees it.
func proef_strook_maten() -> Array[int]:
	return _strook_maten() if not _s.is_empty() else [] as Array[int]

func proef_pad_maat() -> Dictionary:
	return _pad_maat()

func proef_dier_x(n: float) -> float:
	return _dier_x(n)

func proef_op_start_steen() -> bool:
	return _op_start_steen()

func proef_steen_getal(i: int, band: int) -> int:
	return _steen_getal(i, band)

func proef_rij_van_steen(i: int, band: int) -> int:
	return _rij_van_steen(i, band)

func proef_zinnen() -> Dictionary:
	return _zinnen()

func proef_x_op_rij(n: float, z0: float) -> float:
	return _x_op_rij(n, z0, int(_s.get("band", 3)))

func proef_pad_maat_van(band: int) -> Dictionary:
	return _pad_maat_van(band)

func proef_steen_plek(i: int, band: int) -> Dictionary:
	return _steen_plek(i, band)

func proef_trap_plek() -> Dictionary:
	return _trap_plek()
