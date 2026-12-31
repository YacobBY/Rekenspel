class_name UiGlinster
extends Control
## The glitter over a THING a game hangs on, in the room of an upright screen
## (owner 2026-12-29: "De icoontjes bij elke opdracht zijn misschien een beetje
## saai.  Het zou leuker zijn als de kinderen zelf kunnen zien waar de klikbare
## opdrachten zijn als die een beetje glitteren ofzo, zodat er geen icoontjes bij
## hoeven").  It takes the place of the small round pictogram (`Hits.Spot.pip`,
## `Hits.PIPS`): `Hits._zet_tegel` lays it over the thing's box and the thing
## itself takes the tap, as before.
##
## A handful of four-pointed stars that light up and go out, each on a place of
## its own inside the box and on another place the next time.  Drawn only: no
## state, no hotspot, no node per star.  With reduced motion (and in a test:
## `World.levendig()` is false there) the stars stand still, so the mark is
## still there.

const GOUD := Color("#FFD24A")
const RAND := Color("#D98A1E")
const WIT := Color("#FFFDF2")

const MIN_STERREN := 4
const MAX_STERREN := 8
const PER_STER := 1000.0      ## square units of box per star
const STRAAL := 9.0           ## the long point of a star at its brightest, units
const DUUR_MIN := 1.5         ## seconds from dark to dark
const DUUR_EXTRA := 1.3

var zaad := 0
var _t := 0.0

func _init() -> void:
	name = "Glinster"
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if not is_visible_in_tree() or not World.levendig():
		return
	_t += delta
	queue_redraw()

## How many stars a box of this size carries.
static func aantal(maat: Vector2) -> int:
	return clampi(int(round(maat.x * maat.y / PER_STER)), MIN_STERREN, MAX_STERREN)

## Star `i` at time `t`: `{p: place in the box, a: 0..1 brightness}`.  A pure
## function of the seed, the box and the time, so a test can ask it.
static func ster(zaad_: int, i: int, maat: Vector2, t: float, stil: bool) -> Dictionary:
	var duur := DUUR_MIN + DUUR_EXTRA * _kans(zaad_, i, 0, 11)
	var loop := 0
	var deel := 0.3 + 0.4 * _kans(zaad_, i, 0, 13)
	if not stil:
		# the stars take turns: spread evenly over the beat, so that at every
		# moment about half of them are alight
		var n := aantal(maat)
		var u := t / duur + (float(i) + 0.3 * _kans(zaad_, i, 0, 17)) / float(n)
		loop = int(floor(u))
		deel = u - floor(u)
	# a place inside the ellipse of the box: its corners are air round the thing
	var hoek := TAU * _kans(zaad_, i, loop, 23)
	var ver := sqrt(_kans(zaad_, i, loop, 29)) * 0.86
	var p := maat * 0.5 + Vector2(cos(hoek) * maat.x * 0.5, sin(hoek) * maat.y * 0.5) * ver
	return {"p": p, "a": sin(PI * deel), "groot": 0.7 + 0.3 * _kans(zaad_, i, loop, 31)}

static func _kans(zaad_: int, i: int, loop: int, zout: int) -> float:
	return float(absi(hash([zaad_, i, loop, zout])) % 10007) / 10007.0

func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var stil := not World.levendig()
	for i in aantal(size):
		var s := ster(zaad, i, size, _t, stil)
		var a: float = s["a"]
		if a < 0.04:
			continue
		var r: float = STRAAL * float(s["groot"]) * (0.45 + 0.55 * a)
		var p: Vector2 = s["p"]
		draw_circle(p, r * 0.95, Color(GOUD, a * 0.22))
		_ster(p, r + 1.3, Color(RAND, a * 0.85))
		_ster(p, r, Color(GOUD, a))
		_ster(p, r * 0.45, Color(WIT, a))

## A four-pointed star: long points up, down, left and right.
func _ster(p: Vector2, r: float, kleur: Color) -> void:
	var binnen := r * 0.3
	var punten := PackedVector2Array()
	for k in 8:
		var hoek := TAU * float(k) / 8.0 - PI * 0.5
		punten.append(p + Vector2(cos(hoek), sin(hoek)) * (r if k % 2 == 0 else binnen))
	draw_colored_polygon(punten, kleur)
