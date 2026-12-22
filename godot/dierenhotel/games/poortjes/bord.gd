class_name PoortjesBord
extends Control
## poortjes — the gates LARGE and from above, while De poortjes runs (the way
## the snoeppot brings its jar forward, `SnoeppotGlas`).  From the bottom up:
## the S pups at the hedge (with their number on a little board), the hedge
## with its gates — every gate with its sign (`× 8`), in the order of the strip,
## left to right — and at the top the party table with its flag T.  Groep 5 has
## two hedges: the first gate (`× 4`) stands open below, the asked ones above.
##
## After the right answer (`loop`) the pups walk through the right gate and
## come out at the table changed by it: every pup a little group of k (× k),
## plus a group of r (+ r).  A miss changes NOTHING here: no pup moves, no gate
## lights up (commit first, then watch; HOTEL.md §9).
##
## Not a button: a tap goes through it.  `Hits` puts it down and clears it
## (`kind: "eigen"`); its size it asks the game at every placement (`meet`).

const Beurt := preload("res://games/poortjes/beurt.gd")

const KL_GRAS := Color("#CFEBC0")
const KL_GRAS_D := Color("#A9D597")
const KL_HEG := Color("#5FAF66")
const KL_HEG_D := Color("#3F8A4A")
const KL_POORT := Color("#E9D2A8")
const KL_HOUT := Color("#9C6638")
const KL_BORD := Color("#FFFFFF")
const KL_BORD_D := Color("#B98F62")
const KL_GOED := Color("#FFE27A")
const KL_TAFEL := Color("#E8A9C4")
const KL_TAFEL_D := Color("#C27B9A")
const KL_VLAG := Color("#FFFFFF")
const KL_STOK := Color("#7A5A3A")
const KL_PUP := Color("#C98B55")
const KL_PUP_D := Color("#8A5A30")
const KL_PUP2 := Color("#F2C48D")      ## the pups that jump out of the hedge (+ r)
const KL_TEKST := Color("#5A3A28")
const KL_RAND := Color("#8FB07A")

## In units (u): the view is BREED × hoogte(b) units.
const BREED := 16.0
const LOOP_S := 1.8      ## seconds: the pups walk through and come out changed

## What the size is: `func() -> Vector2`, from the game.
var meet: Callable = Callable()
## 0 … 1: 0 = the pups at the hedge, 1 = everyone at the party table.
var voort := 0.0:
	set(w):
		voort = clampf(w, 0.0, 1.0)
		queue_redraw()

var _b: Dictionary = {}
var _tw: Tween = null
var _font: Font = null

func _init() -> void:
	name = "PoortjesBord"
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

## Height in units for a turn: groep 5 has a second hedge.
static func hoogte(beurt: Dictionary) -> float:
	return 13.0 if int(beurt.get("band", 4)) >= 5 else 10.0

## Width over height of the view.
static func verhouding(beurt: Dictionary) -> float:
	return BREED / hoogte(beurt)

func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

## Show this turn; `af` puts everyone at the table at once (a reload after the
## right answer, reduced motion).
func zet(beurt: Dictionary, af := false) -> void:
	_b = beurt.duplicate(true)
	voort = 1.0 if af else 0.0
	if meet.is_valid():
		var m: Variant = meet.call()
		if m is Vector2:
			size = m
	queue_redraw()

## The right answer: the pups go through.
func loop() -> void:
	if _tw != null:
		_tw.kill()
		_tw = null
	if Ui.rust_modus() or DisplayServer.get_name() == "headless" or not is_inside_tree():
		voort = 1.0
		return
	_tw = create_tween()
	_tw.tween_property(self, "voort", 1.0, LOOP_S).from(0.0)

# ------------------------------------------------------------- de indeling

## The gates of the asked hedge, left to right: [{tekst, goed}].
static func poorten(beurt: Dictionary, af: bool) -> Array:
	var uit: Array = []
	if str(beurt.get("soort", "kies")) == "kies":
		var lijst: Array = beurt.get("poorten", [])
		for i in lijst.size():
			uit.append({"tekst": Beurt.tekst(lijst[i]), "goed": i == int(beurt.get("goed", -1))})
		return uit
	var b := int(beurt.get("band", 4))
	var g := int((beurt.get("getal", {}) as Dictionary).get("goed", 0))
	var tal := str(g) if af else Beurt.GAT
	if b <= 3:
		uit.append({"tekst": "%s %s" % [Beurt.PLUS, tal], "goed": true})
	elif b == 4:
		uit.append({"tekst": "%s %s" % [Beurt.MAAL, tal], "goed": true})
	else:
		uit.append({"tekst": Beurt.tekst(beurt["poort"]), "goed": true})
	return uit

## The open first gate below (groep 5), or "".
static func eerste_tekst(beurt: Dictionary, af: bool) -> String:
	if int(beurt.get("band", 4)) < 5:
		return ""
	if str(beurt.get("soort", "kies")) == "kies":
		return Beurt.tekst(beurt["eerste"])
	return "%s %s" % [Beurt.MAAL, str(int(beurt.get("k", 0))) if af else Beurt.GAT]

## The groups at the table after the walk: [{n, kleur}] — S groups of k (× k)
## and one of r (+ r); groep 3: the S pups and a group of a.
static func groepen(beurt: Dictionary) -> Array:
	var s := int(beurt.get("start", 0))
	var b := int(beurt.get("band", 4))
	var uit: Array = []
	if b <= 3:
		uit.append({"n": s, "nieuw": false})
		uit.append({"n": int(beurt.get("r", 0)), "nieuw": true})
		return uit
	for i in s:
		uit.append({"n": int(beurt.get("k", 0)), "nieuw": false})
	if b >= 5:
		uit.append({"n": int(beurt.get("r", 0)), "nieuw": true})
	return uit

## An upright phone: how wide (units) one group at the table may be — all of them
## side by side, and the fullest one (rows of three) inside the table's height.
static func groep_breed(gr: Array, ruim: float) -> float:
	var rijen := 1
	for g in gr:
		rijen = maxi(rijen, ceili(float(int((g as Dictionary)["n"])) / 3.0))
	return minf(ruim / float(maxi(1, gr.size())), 2.1 / float(rijen) * 3.7)

# ------------------------------------------------------------------ tekenen

func _draw() -> void:
	if _b.is_empty():
		return
	if _font == null:
		_font = UiThema.laad_font(true)
		if _font == null:
			_font = ThemeDB.fallback_font
	var h := hoogte(_b)
	var u := minf(size.x / BREED, size.y / h)
	var o := Vector2((size.x - BREED * u) * 0.5, (size.y - h * u) * 0.5)
	var af := voort >= 0.999
	draw_rect(Rect2(o, Vector2(BREED, h) * u), KL_GRAS)
	draw_rect(Rect2(o, Vector2(BREED, h) * u), KL_RAND, false, maxf(1.0, u * 0.08))
	# the party table and its flag, at the top
	var tafel := Rect2(o + Vector2(0.8, 0.5) * u, Vector2(BREED - 1.6, 2.6) * u)
	draw_rect(tafel, KL_TAFEL)
	draw_rect(tafel, KL_TAFEL_D, false, maxf(1.0, u * 0.1))
	var stok := o + Vector2(BREED - 1.4, 0.3) * u
	draw_rect(Rect2(stok, Vector2(0.15, 3.0) * u), KL_STOK)
	var vlag := Rect2(stok + Vector2(-2.6, 0.0) * u, Vector2(2.6, 1.4) * u)
	draw_rect(vlag, KL_VLAG)
	draw_rect(vlag, KL_TAFEL_D, false, maxf(1.0, u * 0.08))
	_tekst(vlag, str(int(_b.get("doel", 0))), u * 1.0)
	# the hedges: the asked one, and groep 5's first one below it
	var y_heg := 4.6
	var gates := poorten(_b, af)
	var vakken := _heg(o, u, y_heg, gates, af)
	var eerste := eerste_tekst(_b, af)
	var y_pups := 8.0
	var door_x := 0.0
	var goed_i := 0
	for i in gates.size():
		if bool((gates[i] as Dictionary)["goed"]):
			goed_i = i
	if not vakken.is_empty():
		door_x = (vakken[goed_i] as Rect2).get_center().x
	if not eerste.is_empty():
		_heg(o, u, 7.8, [{"tekst": eerste, "goed": true}], af)
		y_pups = 11.0
	# the pups at the hedge, or on their way through the right gate
	var s := int(_b.get("start", 0))
	var stap := clampf(voort * 2.0, 0.0, 1.0)
	if voort < 0.5:
		for i in s:
			var thuis := o + Vector2(BREED * 0.5 - 2.4 + float(i % 5) * 1.2, y_pups + floorf(float(i) / 5.0) * 1.3) * u
			var doel := Vector2(door_x, o.y + (y_heg + 0.6) * u)
			var p := thuis.lerp(doel, stap)
			if not eerste.is_empty():
				# groep 5: first through the open `× k` gate below, then on to
				# the asked gate — never straight through the lower hedge
				var via := Vector2(o.x + BREED * 0.5 * u, o.y + (7.8 + 0.6) * u)
				p = thuis.lerp(via, stap * 2.0) if stap < 0.5 else via.lerp(doel, (stap - 0.5) * 2.0)
			_pup(p, u * 0.5, KL_PUP)
		# the number of pups on a little board beside them
		var bord := Rect2(o + Vector2(1.0, y_pups) * u, Vector2(2.2, 1.3) * u)
		draw_rect(bord, KL_BORD)
		draw_rect(bord, KL_BORD_D, false, maxf(1.0, u * 0.08))
		_tekst(bord, str(s), u * 0.95)
	# at the table: the groups the gates made
	if voort >= 0.5:
		var gr := groepen(_b)
		var a := clampf((voort - 0.5) * 2.0, 0.0, 1.0)
		var ruim := BREED - 5.0
		var breed_groep := minf(1.5, ruim / float(maxi(1, gr.size())))
		if Ui.staand():
			# an upright phone: as large as the table allows, clear of the flag
			ruim = BREED - 5.4
			breed_groep = groep_breed(gr, ruim)
		var x0 := o.x + (1.2 + (ruim - breed_groep * float(gr.size())) * 0.5) * u
		for j in gr.size():
			var g: Dictionary = gr[j]
			var n := int(g["n"])
			var kl: Color = KL_PUP2 if bool(g["nieuw"]) else KL_PUP
			kl.a = a
			var hoek := Vector2(x0 + float(j) * breed_groep * u, o.y + 0.9 * u)
			var cel := breed_groep * u / 3.7      # a gap between the groups
			for q in n:
				var c := hoek + Vector2((float(q % 3) + 0.5) * cel, (floorf(float(q) / 3.0) + 0.5) * cel * 0.95)
				_pup(c, cel * 0.42, kl)

## One hedge across the view at height `y` (units) with its gates evenly
## spaced; returns the gates' openings (frame rects), left to right.
func _heg(o: Vector2, u: float, y: float, gates: Array, af: bool) -> Array:
	var band := Rect2(o + Vector2(0.3, y) * u, Vector2(BREED - 0.6, 1.3) * u)
	draw_rect(band, KL_HEG)
	draw_rect(band, KL_HEG_D, false, maxf(1.0, u * 0.1))
	var uit: Array = []
	var n := maxi(1, gates.size())
	var stuk := (BREED - 0.6) / float(n)
	for i in gates.size():
		var g: Dictionary = gates[i]
		var mid := o.x + (0.3 + stuk * (float(i) + 0.5)) * u
		var gat := Rect2(Vector2(mid - 0.9 * u, band.position.y), Vector2(1.8 * u, band.size.y))
		draw_rect(gat, KL_POORT)
		draw_rect(Rect2(gat.position, Vector2(0.18 * u, gat.size.y)), KL_HOUT)
		draw_rect(Rect2(Vector2(gat.end.x - 0.18 * u, gat.position.y), Vector2(0.18 * u, gat.size.y)), KL_HOUT)
		uit.append(gat)
		# the sign under the opening, on the pups' side: big enough to read
		var bord := Rect2(Vector2(mid - 1.5 * u, band.end.y + 0.1 * u), Vector2(3.0 * u, 1.15 * u))
		var kl := KL_GOED if af and bool(g["goed"]) else KL_BORD
		draw_rect(bord, kl)
		draw_rect(bord, KL_BORD_D, false, maxf(1.0, u * 0.08))
		_tekst(bord, str(g["tekst"]), u * 0.8)
	return uit

func _pup(c: Vector2, r: float, kl: Color) -> void:
	var oor := KL_PUP_D
	oor.a = kl.a
	draw_circle(c + Vector2(-r * 0.75, -r * 0.55), r * 0.45, oor)
	draw_circle(c + Vector2(r * 0.75, -r * 0.55), r * 0.45, oor)
	draw_circle(c, r, kl)
	var neus := Color(0.2, 0.15, 0.1, kl.a)
	draw_circle(c + Vector2(0, r * 0.25), r * 0.18, neus)

func _tekst(r: Rect2, t: String, grootte: float) -> void:
	var fs := maxi(8, int(grootte))
	var m := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
	if m.x > r.size.x * 0.92 and m.x > 0.0:
		fs = maxi(8, int(float(fs) * r.size.x * 0.92 / m.x))
		m = _font.get_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
	var p := Vector2(r.position.x, r.position.y + (r.size.y - m.y) * 0.5 + _font.get_ascent(fs))
	draw_string(_font, p, t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, KL_TEKST)
