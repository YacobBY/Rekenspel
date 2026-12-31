class_name SchooltjeBord
extends Control
## The chalkboard of Schooltje spelen, LARGE and seen from the front while the
## game runs (the way `groei` brings its measuring stick forward).  On the slate
## stands the sum of this step in chalk, and beside or under it the boxes the
## child writes the answer in (`UiSchrijfvlak`, the one thing on the board that
## takes a finger).  Three small stars count the sums of the lesson; when the
## lesson is over the three sums stand there with their answers, each with the
## teacher's curl.
##
## `Hits` puts it down (`kind: "eigen"`); its size it asks the game at every
## placement (`meet`).  The frame and the slate let a tap through; only the
## writing boxes catch the finger.

const KL_HOUT := Color("#C89A6B")
const KL_HOUT_D := Color("#A97C50")
const KL_LEI := Color("#3F6F5C")
const KL_LEI_D := Color("#386352")
const KL_KRIJT := Color("#F7F4EA")
const KL_KRIJT_Z := Color(0.97, 0.96, 0.92, 0.55)
const KL_GOUD := Color("#FFD966")
const KL_SCHADUW := Color(0.29, 0.231, 0.2, 0.18)
const KL_SPONS := Color("#F2C879")

const LIJST := 9.0          ## the wooden frame
const RICHEL := 12.0        ## the ledge under the slate
const BINNEN := 10.0        ## air between the frame and what is written
const BREED_VANAF := 1.75   ## from this width : height on, sum and boxes share ONE line

var p: Dictionary = {}
var meet: Callable = Callable()
## The boxes to write in — on the board itself, or (`los`, an upright phone)
## null: they lie in the panel under the thumb then, and the board only shows
## the sum with an empty frame behind it, and the answer in gold once written.
var vlak: UiSchrijfvlak = null
var los := false
var _sleutel := ""

func _init(vlak_los := false) -> void:
	name = "SchooltjeBord"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	los = vlak_los
	if not los:
		vlak = UiSchrijfvlak.new()
		vlak.name = "Schrijfvlak"
		add_child(vlak)
	resized.connect(_leg)

func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(120.0, m.x), maxf(96.0, m.y))

## The size of the board for a free piece of the frame `vak`: as large as it
## gets, never flatter than a line of sum and boxes needs and never a tower.
## `vlak_los`: the board only SHOWS the sum (the boxes lie in the panel): one
## line, no higher than it is read from.
static func maat_in(vak: Vector2, vlak_los := false) -> Vector2:
	var w := minf(vak.x, 560.0)
	var h := minf(vak.y, 340.0)
	if vlak_los:
		h = minf(h, maxf(96.0, w * 0.42))
		return Vector2(floorf(w), floorf(h))
	# one line of sum and boxes is at most this high for its width, and two
	# lines at most this wide for their height
	h = minf(h, w * 0.95)
	w = minf(w, h * 3.2)
	return Vector2(floorf(w), floorf(h))

## Show this (`spel.gd:bord_params`): {stap, som, goed, hokjes, klaar (sums done),
## af (bool), sommen (all three, for the end)}.
func zet(params: Dictionary) -> void:
	p = params.duplicate(true)
	var af := bool(p.get("af", false))
	var sleutel := "%s|%s|%d" % [str(p.get("stap", "")), str(p.get("som", "")), int(p.get("goed", 0))]
	if vlak != null:
		zet_vlak(vlak, p, sleutel != _sleutel)
	_sleutel = sleutel
	_leg()
	queue_redraw()

## Put the question of `q` on a writing vlak (the board's own, or the one in the
## panel): a new question empties it, the end of the lesson hides it.
static func zet_vlak(v: UiSchrijfvlak, q: Dictionary, nieuw: bool) -> void:
	if bool(q.get("af", false)) or q.is_empty():
		v.visible = false
		return
	v.visible = true
	if nieuw:
		v.vraag(int(q.get("hokjes", 2)), int(q.get("goed", 0)))

## What the board shows in words and numbers now — the test reads this to prove
## no answer stands there before it is written.
static func inhoud(q: Dictionary) -> Array[String]:
	var uit: Array[String] = []
	if bool(q.get("af", false)):
		for s in (q.get("sommen", []) as Array):
			uit.append("%s %d" % [UiTekst.schoolteken(str(s["som"])), int(s["goed"])])
	else:
		var som := UiTekst.schoolteken(str(q.get("som", "")))
		uit.append("%s %d" % [som, int(q.get("goed", 0))] if bool(q.get("geschreven", false)) else som)
	return uit

# ------------------------------------------------------------------- de maten

func _lei() -> Rect2:
	return Rect2(Vector2(LIJST, LIJST), size - Vector2(2.0 * LIJST, 2.0 * LIJST + RICHEL))

func _binnen() -> Rect2:
	return _lei().grow(-BINNEN)

func _breed() -> bool:
	return bool(_vakken()["breed"])

## Where the sum stands, and where the boxes.
func _vakken() -> Dictionary:
	return vakken_bij(size, int(p.get("hokjes", 2)))

## The same for a board of this size with `n` boxes (static: the game chooses
## the piece of the frame that gives the largest boxes).  {som, vlak, ster,
## breed (sum and boxes on ONE line), hokje (the size of one box)}.  Of the two
## arrangements the one with the larger boxes.
static func vakken_bij(maat: Vector2, n: int) -> Dictionary:
	var lei := Rect2(Vector2(LIJST, LIJST), maat - Vector2(2.0 * LIJST, 2.0 * LIJST + RICHEL))
	var b := lei.grow(-BINNEN)
	var ster := clampf(b.size.y * 0.12, 10.0, 18.0)
	var veld := Rect2(b.position + Vector2(0.0, ster + 4.0), b.size - Vector2(0.0, ster + 4.0))
	# one line: "6 × 7 =" and the boxes behind it, on six tenths of the width
	var vb := veld.size.x * 0.6
	var een := {"som": Rect2(veld.position, Vector2(veld.size.x - vb - 10.0, veld.size.y)),
		"vlak": Rect2(Vector2(veld.end.x - vb, veld.position.y), Vector2(vb, veld.size.y)),
		"ster": ster, "breed": true}
	# two lines: the sum over the boxes
	var som_h := clampf(veld.size.y * 0.28, 24.0, 64.0)
	var twee := {"som": Rect2(veld.position, Vector2(veld.size.x, som_h)),
		"vlak": Rect2(veld.position + Vector2(0.0, som_h + 4.0), veld.size - Vector2(0.0, som_h + 4.0)),
		"ster": ster, "breed": false}
	for m in [een, twee]:
		m["hokje"] = UiSchrijfvlak.hokje_in((m["vlak"] as Rect2).size, n, 0).size
	var a: Vector2 = een["hokje"]
	var c: Vector2 = twee["hokje"]
	return een if minf(a.x, a.y * 0.8) >= minf(c.x, c.y * 0.8) else twee

## How good a board of this size is to write on: the short side of a box.
static func waarde(maat: Vector2, n: int) -> float:
	if maat.x < 80.0 or maat.y < 60.0:
		return 0.0
	var h: Vector2 = vakken_bij(maat, n)["hokje"]
	return minf(h.x, h.y * 0.8)

func _leg() -> void:
	if vlak == null or size.x < 32.0 or size.y < 32.0:
		return
	var v: Rect2 = _vakken()["vlak"]
	vlak.position = v.position.floor()
	vlak.size = v.size.floor()

# ------------------------------------------------------------------- tekenen

func _draw() -> void:
	if size.x < 32.0 or size.y < 32.0:
		return
	var f := get_theme_default_font()
	# the frame, its shadow and the slate
	_vak(Rect2(Vector2(0.0, 4.0), size - Vector2(0.0, 4.0)), KL_SCHADUW, 14)
	_vak(Rect2(Vector2.ZERO, size - Vector2(0.0, 4.0)), KL_HOUT, 14, KL_HOUT_D)
	var lei := _lei()
	_vak(lei, KL_LEI, 8, KL_LEI_D)
	# a wipe of old chalk across the slate
	draw_line(lei.position + Vector2(lei.size.x * 0.12, lei.size.y * 0.2),
		lei.position + Vector2(lei.size.x * 0.5, lei.size.y * 0.12), Color(1, 1, 1, 0.035), lei.size.y * 0.16)
	draw_line(lei.position + Vector2(lei.size.x * 0.55, lei.size.y * 0.8),
		lei.position + Vector2(lei.size.x * 0.9, lei.size.y * 0.7), Color(1, 1, 1, 0.03), lei.size.y * 0.14)
	# the ledge: a piece of chalk and the sponge
	var ry := lei.end.y + 3.0
	_vak(Rect2(Vector2(LIJST + 2.0, ry), Vector2(size.x - 2.0 * LIJST - 4.0, RICHEL - 5.0)), KL_HOUT_D, 3)
	_vak(Rect2(Vector2(size.x * 0.2, ry - 3.0), Vector2(22.0, 5.0)), KL_KRIJT, 2)
	_vak(Rect2(Vector2(size.x * 0.68, ry - 6.0), Vector2(28.0, 9.0)), KL_SPONS, 3)
	if p.is_empty() or f == null:
		return
	var m := _vakken()
	var b := _binnen()
	var ster: float = m["ster"]
	if bool(p.get("af", false)):
		_teken_af(f, b)
		return
	# the lesson's three sums as stars: gold when written
	var klaar := int(p.get("klaar", 0))
	for i in SchooltjeBeurt.AANTAL:
		var midden := b.position + Vector2(ster * 0.6 + i * ster * 1.35, ster * 0.55)
		_ster(midden, ster * 0.55, KL_GOUD if i < klaar else KL_KRIJT_Z, i < klaar)
	# the sum, as large as its place lets it be
	var som: Rect2 = m["som"]
	var tekst := UiTekst.schoolteken(str(p.get("som", "")))
	var fs := int(minf(som.size.y * 0.62, 72.0))
	while fs > 12 and f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > som.size.x:
		fs -= 2
	var asc := f.get_ascent(fs)
	var desc := f.get_descent(fs)
	var basis := som.position.y + (som.size.y + asc - desc) * 0.5
	if _breed() and vlak != null:
		# on the boxes' own line: the middle of a box
		var hok := vlak.hokje_rect(0)
		basis = vlak.position.y + hok.position.y + (hok.size.y + asc - desc) * 0.5
	if los:
		_teken_los(f, tekst, m)
		return
	draw_string(f, Vector2(som.position.x, basis), tekst,
		HORIZONTAL_ALIGNMENT_RIGHT if _breed() else HORIZONTAL_ALIGNMENT_CENTER, som.size.x, fs, KL_KRIJT)

## The boxes lie in the panel: here the sum with an empty frame behind it, and
## in that frame the answer in gold as soon as it is written (`p.geschreven`).
func _teken_los(f: Font, tekst: String, m: Dictionary) -> void:
	var b := _binnen()
	var ster: float = m["ster"]
	var veld := Rect2(b.position + Vector2(0.0, ster + 4.0), b.size - Vector2(0.0, ster + 4.0))
	var n := int(p.get("hokjes", 2))
	var fs := int(minf(veld.size.y * 0.66, 84.0))
	var hok := Vector2(fs * 0.62 * n + fs * 0.3, fs * 1.15)
	var gat := fs * 0.25
	while fs > 14 and f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + gat + hok.x > veld.size.x:
		fs -= 2
		hok = Vector2(fs * 0.62 * n + fs * 0.3, fs * 1.15)
		gat = fs * 0.25
	var som_b := f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var links := veld.position.x + (veld.size.x - som_b - gat - hok.x) * 0.5
	var asc := f.get_ascent(fs)
	var desc := f.get_descent(fs)
	var basis := veld.position.y + (veld.size.y + asc - desc) * 0.5
	draw_string(f, Vector2(links, basis), tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, KL_KRIJT)
	var kader := Rect2(Vector2(links + som_b + gat, veld.get_center().y - hok.y * 0.5), hok)
	var vak := StyleBoxFlat.new()
	vak.bg_color = Color(1, 1, 1, 0.07)
	vak.border_color = KL_KRIJT_Z
	vak.set_border_width_all(2)
	vak.set_corner_radius_all(int(minf(12.0, hok.y * 0.16)))
	vak.anti_aliasing = true
	draw_style_box(vak, kader)
	if bool(p.get("geschreven", false)):
		draw_string(f, Vector2(kader.position.x, basis), str(int(p.get("goed", 0))),
			HORIZONTAL_ALIGNMENT_CENTER, kader.size.x, fs, KL_GOUD)

## The lesson is over: the three sums with their answers, a curl behind each.
func _teken_af(f: Font, b: Rect2) -> void:
	var sommen: Array = p.get("sommen", [])
	if sommen.is_empty():
		return
	var rij := b.size.y / float(sommen.size())
	var fs := int(rij * 0.6)
	var breedst := 0.0
	var regels: Array[String] = []
	for s in sommen:
		regels.append("%s %d" % [UiTekst.schoolteken(str(s["som"])), int(s["goed"])])
	for r in regels:
		breedst = maxf(breedst, f.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var ruimte := b.size.x - rij * 0.9
	if breedst > ruimte:
		fs = maxi(12, int(fs * ruimte / breedst))
		breedst = 0.0
		for r in regels:
			breedst = maxf(breedst, f.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var links := b.position.x + maxf(0.0, (b.size.x - breedst - rij * 0.9) * 0.5)
	for i in regels.size():
		var asc := f.get_ascent(fs)
		var desc := f.get_descent(fs)
		var y := b.position.y + i * rij + (rij + asc - desc) * 0.5
		var som_deel := UiTekst.schoolteken(str(sommen[i]["som"])) + " "
		draw_string(f, Vector2(links, y), som_deel, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, KL_KRIJT)
		var x := links + f.get_string_size(som_deel, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(x, y), str(int(sommen[i]["goed"])), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, KL_GOUD)
		_krul(Vector2(links + breedst + rij * 0.45, b.position.y + i * rij + rij * 0.5), rij * 0.3)

## The teacher's curl for "good": a loop with a tail, in gold chalk.
func _krul(m: Vector2, r: float) -> void:
	var punten := PackedVector2Array()
	for i in 25:
		var t := i / 24.0
		var hoek := -PI * 0.25 + t * TAU * 1.15
		var straal := r * (0.55 + 0.45 * t)
		punten.append(m + Vector2(cos(hoek) * straal * 0.8 - r * 0.2 + t * r * 0.9, -sin(hoek) * straal))
	draw_polyline(punten, KL_GOUD, maxf(2.5, r * 0.18), true)

func _ster(m: Vector2, r: float, kl: Color, vol: bool) -> void:
	var punten := PackedVector2Array()
	for i in 10:
		var hoek := -PI * 0.5 + i * PI / 5.0
		punten.append(m + Vector2.from_angle(hoek) * (r if i % 2 == 0 else r * 0.45))
	if vol:
		draw_colored_polygon(punten, kl)
	else:
		punten.append(punten[0])
		draw_polyline(punten, kl, 1.5, true)

func _vak(r: Rect2, kl: Color, hoek: int, rand: Color = Color(0, 0, 0, 0)) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = kl
	s.set_corner_radius_all(hoek)
	s.anti_aliasing = true
	if rand.a > 0.0:
		s.border_color = rand
		s.set_border_width_all(2)
	draw_style_box(s, r)
