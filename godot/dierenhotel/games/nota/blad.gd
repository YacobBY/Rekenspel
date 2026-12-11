class_name NotaBlad
extends Control
## Stip's bill, large (`kind: "eigen"`, never a button): three lines as Stip
## wrote them — pictogram, sum, amount — and in groep 5 the total line under
## them.  Nothing on it changes before a right answer: no line is marked after
## a miss.  After card 1 the wrong line gets a frame (or every line a ✔ when
## everything was right); after card 2 Stip strikes the wrong amount through
## and writes the right one beside it; after card 3 the total stands in its
## line; at the end Stip's stamp ✔.

const PAPIER := Color("#FFFBEF")
const RAND := Color("#C9B98F")
const INKT := Color("#3E4259")
const ZACHT := Color("#8A8FA8")
const KADER := Color("#F6C944")
const GOED := Color("#3E9E62")
const STEMPEL := Color("#E86A8E")

## What sets the size: `func() -> Vector2`, from the game.
var meet: Callable = Callable()
var B: Dictionary = {}
## {gevonden, hersteld, totaal, af}: how far the turn is (only right answers
## move it).
var staat: Dictionary = {}
static var _font: Font = null

func _init() -> void:
	name = "NotaBlad"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	resized.connect(queue_redraw)

## How many rows the bill has: three lines, plus the total in groep 5.
static func rijen(b: Dictionary) -> int:
	return 4 if not (b.get("totaal", {}) as Dictionary).is_empty() else 3

## Width / height of the bill.
static func verhouding(b: Dictionary) -> float:
	return 7.4 / (float(rijen(b)) + 1.0)

func inhoud_maat() -> Vector2:
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

func zet(b: Dictionary, st: Dictionary) -> void:
	B = b
	staat = st.duplicate()
	queue_redraw()

## What the bill shows now, as text (the tests read it): one string per row.
func tekst_regels() -> Array:
	var uit: Array = []
	if B.is_empty():
		return uit
	var regels: Array = B["regels"]
	for i in regels.size():
		var r: Dictionary = regels[i]
		var t := NotaBeurt.regel_tekst(r)
		if bool(staat.get("hersteld", false)) and bool(r.get("fout", false)):
			t += " %s %s" % [NotaBeurt.ICOON_AF, NotaBeurt.euro(int(r["goed"]))]
		uit.append(t)
	var tot: Dictionary = B.get("totaal", {})
	if not tot.is_empty():
		var waarde := NotaBeurt.euro(int(tot["goed"])) if bool(staat.get("totaal", false)) else "__"
		# the addends only once the bill is right (card 1 and 2 done): before
		# that they would show the right amount of the wrong line (review golf3)
		var som := str(tot["som"]) if bool(staat.get("hersteld", false)) else "…"
		uit.append("%s %s = %s" % [NotaBeurt.ICOON, som, waarde])
	return uit

## The row that carries a frame (the wrong line once it was found), or -1.
func gemarkeerd() -> int:
	if not bool(staat.get("gevonden", false)):
		return -1
	return int(B.get("fout", -1))

static func _letter() -> Font:
	if _font == null:
		_font = UiThema.laad_font(true)
	return _font

func _draw() -> void:
	if B.is_empty() or size.x < 8.0 or size.y < 8.0:
		return
	var f := _letter()
	var vak := Rect2(Vector2.ZERO, size)
	draw_rect(vak, PAPIER)
	draw_rect(vak, RAND, false, maxf(2.0, size.y * 0.012))
	var n := rijen(B)
	var rij_h := size.y / (float(n) + 1.0)
	var marge := rij_h * 0.5
	var teksten := tekst_regels()
	# one font size for every row: as large as the widest row allows
	var fs := int(rij_h * 0.52)
	for t in teksten:
		while fs > 8 and f.get_string_size(str(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - marge * 2.6:
			fs -= 1
	var regels: Array = B["regels"]
	for i in n:
		var top := marge + rij_h * float(i)
		var basis := top + rij_h * 0.5 + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5
		var x := marge
		if i == 3:
			draw_line(Vector2(marge, top + 1.0), Vector2(size.x - marge, top + 1.0), INKT, maxf(1.5, rij_h * 0.04))
		if i == gemarkeerd():
			draw_rect(Rect2(Vector2(marge * 0.5, top + rij_h * 0.08), Vector2(size.x - marge, rij_h * 0.84)),
				KADER, false, maxf(3.0, rij_h * 0.08))
		if i < 3:
			var r: Dictionary = regels[i]
			var links := "%s %s = " % [str(r["icoon"]), str(r["som"])]
			draw_string(f, Vector2(x, basis), links, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INKT)
			x += f.get_string_size(links, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var bedrag := NotaBeurt.euro(int(r["staat"]))
			var bw := f.get_string_size(bedrag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var fout := bool(r.get("fout", false))
			var hersteld := bool(staat.get("hersteld", false)) and fout
			draw_string(f, Vector2(x, basis), bedrag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ZACHT if hersteld else INKT)
			if hersteld:
				var y := basis - f.get_ascent(fs) * 0.35
				draw_line(Vector2(x - 2.0, y), Vector2(x + bw + 2.0, y), STEMPEL, maxf(2.0, fs * 0.12))
				draw_string(f, Vector2(x + bw + fs * 0.5, basis), NotaBeurt.euro(int(r["goed"])),
					HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOED)
			elif bool(staat.get("gevonden", false)) and int(B.get("fout", -1)) < 0:
				draw_string(f, Vector2(x + bw + fs * 0.5, basis), NotaBeurt.ICOON_AF,
					HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOED)
		else:
			var t := str(teksten[3])
			draw_string(f, Vector2(x, basis), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
				GOED if bool(staat.get("totaal", false)) else INKT)
	if bool(staat.get("af", false)):
		var sfs := int(rij_h * 0.8)
		var s := NotaBeurt.ICOON_AF
		var sw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs).x
		var mid := Vector2(size.x - marge - sw * 0.5, size.y - marge * 0.9)
		draw_circle(mid - Vector2(0, f.get_ascent(sfs) * 0.3), sfs * 0.7, Color(STEMPEL, 0.18))
		draw_string(f, mid - Vector2(sw * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs, STEMPEL)
