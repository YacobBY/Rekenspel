class_name ReceptTabel
extends Control
## Het receptenbord groot in beeld (`kind: "eigen"`, zoals `KoekjesBord`): een
## krijtbord met de verhoudingstabel van de beurt.
##
##   🐾 |  b  ▸  G
##   🥚 |  e  ▸  __      ← precies één leeg vakje (geel kader), in de kolom van G
##   🌾 |  s  ▸  s·m     (groep 5: twee rijen)
##   🧺   🥚 23   🍫 74  (groep 5, kaart 2: de voorraadkast)
##
## params (`ReceptBeurt` + het spel): kolommen [b, G], rijen [{icoon, getallen}],
## leeg [rij, 1] of [] (na het goede antwoord: het getal staat er, geel),
## kast [{icoon, heb}] of [], recept true: de kolom van het recept (b dieren)
## geel omlijnd — groep 5 kaart 2: één keer bakken is die kolom.
## Geen pijl met "× m": de factor vinden IS de som.

const KL_BORD := Color("#3E5E4E")
const KL_BORD_D := Color("#2F4A3D")
const KL_LIJST := Color("#B98F62")
const KL_LIJST_L := Color("#E2C094")
const KL_KRIJT := Color("#F4F1E6")
const KL_KRIJT_D := Color(0.96, 0.95, 0.9, 0.35)
const KL_GEEL := Color("#FFD86B")

const PAD := 0.45          ## het bord rond alles
const ICOON_W := 1.2       ## de kolom met de pictogrammen
const KOL_W := 1.8         ## een kolom met getallen
const PIJL_W := 0.6        ## de ▸ tussen de twee kolommen
const KAST_GAT := 0.4
const KAST_H := 1.1

var p: Dictionary = {}
var meet: Callable = Callable()

func _init() -> void:
	name = "ReceptTabel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

func zet(params: Dictionary) -> void:
	p = params.duplicate(true)
	queue_redraw()

## De maat in cellen (een cel = één rij hoog).
static func cellen(q: Dictionary) -> Vector2:
	var rijen := 1 + (q.get("rijen", []) as Array).size()
	var w := 2.0 * PAD + ICOON_W + 2.0 * KOL_W + PIJL_W
	var h := 2.0 * PAD + float(rijen)
	if not (q.get("kast", []) as Array).is_empty():
		h += KAST_GAT + KAST_H
	return Vector2(w, h)

static func maat_bij(cel: float, q: Dictionary) -> Vector2:
	return (cellen(q) * cel).floor()

## Wat er in elk vakje staat, rij voor rij (voor de tests): "" = leeg.
static func vakjes(q: Dictionary) -> Array:
	var uit: Array = []
	var k: Array = q.get("kolommen", [0, 0])
	uit.append(["🐾", str(int(k[0])), str(int(k[1]))])
	var leeg: Array = q.get("leeg", [])
	# `tel` (the payoff, 2026-12-17): the right column shows `tel` recipes —
	# the left column times `tel` — while it counts up after the last answer
	var tel := int(q.get("tel", 0))
	if tel > 0:
		uit[0][2] = str(int(k[0]) * tel)
	var i := 0
	for r in q.get("rijen", []):
		var g: Array = r["getallen"]
		var rechts := str(int(g[1]))
		if tel > 0:
			rechts = str(int(g[0]) * tel)
		elif leeg.size() == 2 and int(leeg[0]) == i:
			rechts = ""
		uit.append([str(r["icoon"]), str(int(g[0])), rechts])
		i += 1
	return uit

func _cel() -> float:
	var c := cellen(p)
	return minf(size.x / c.x, size.y / c.y)

func _draw() -> void:
	if size.x < 16.0 or size.y < 16.0 or p.is_empty():
		return
	var cel := _cel()
	var c := cellen(p)
	var heel := Rect2(Vector2.ZERO, c * cel)
	heel.position = (size - heel.size) * 0.5
	# de houten lijst en het krijtbord
	draw_rect(heel, KL_LIJST)
	draw_rect(heel.grow(-cel * 0.12), KL_LIJST_L, false, maxf(1.0, cel * 0.04))
	var bord := heel.grow(-cel * 0.18)
	draw_rect(bord, KL_BORD)
	var font := get_theme_default_font()
	var o := heel.position + Vector2(PAD, PAD) * cel
	var x0 := o.x
	var x1 := x0 + ICOON_W * cel
	var x2 := x1 + KOL_W * cel + PIJL_W * cel
	var rijen := vakjes(p)
	var leeg: Array = p.get("leeg", [])
	var gevuld := bool(p.get("gevuld", false))
	var fs := int(cel * 0.62)
	for ri in rijen.size():
		var y := o.y + float(ri) * cel
		var rij: Array = rijen[ri]
		if ri > 0:
			draw_line(Vector2(x0, y), Vector2(x2 + KOL_W * cel, y), KL_KRIJT_D, maxf(1.0, cel * 0.05))
		_tekst(font, str(rij[0]), Rect2(Vector2(x0, y), Vector2(ICOON_W * cel, cel)), fs, KL_KRIJT)
		_tekst(font, str(rij[1]), Rect2(Vector2(x1, y), Vector2(KOL_W * cel, cel)), fs, KL_KRIJT)
		_tekst(font, "▸", Rect2(Vector2(x1 + KOL_W * cel, y), Vector2(PIJL_W * cel, cel)),
			int(fs * 0.8), KL_KRIJT_D)
		var vak := Rect2(Vector2(x2, y), Vector2(KOL_W * cel, cel))
		var is_leeg := leeg.size() == 2 and int(leeg[0]) == ri - 1
		if is_leeg:
			draw_rect(vak.grow(-cel * 0.14), KL_GEEL, false, maxf(2.0, cel * 0.08))
		else:
			var geel := (gevuld and int(p.get("gevuld_rij", -1)) == ri - 1) \
				or int(p.get("tel", 0)) > 0
			_tekst(font, str(rij[2]), vak, fs, KL_GEEL if geel else KL_KRIJT)
	# groep 5 kaart 2: het recept (één keer bakken) is de linker getallenkolom
	if bool(p.get("recept", false)):
		draw_rect(Rect2(Vector2(x1, o.y), Vector2(KOL_W * cel, float(rijen.size()) * cel)).grow(-cel * 0.06),
			KL_GEEL, false, maxf(2.0, cel * 0.08))
	# de streep onder de kop
	draw_line(Vector2(x0, o.y + cel), Vector2(x2 + KOL_W * cel, o.y + cel), KL_KRIJT,
		maxf(1.5, cel * 0.07))
	draw_line(Vector2(x1, o.y), Vector2(x1, o.y + float(rijen.size()) * cel), KL_KRIJT,
		maxf(1.5, cel * 0.07))
	# de voorraadkast
	var kast: Array = p.get("kast", [])
	if not kast.is_empty():
		var y := o.y + float(rijen.size()) * cel + KAST_GAT * cel
		var r := Rect2(Vector2(x0, y), Vector2((c.x - 2.0 * PAD) * cel, KAST_H * cel))
		draw_rect(r, KL_BORD_D)
		_tekst(font, "🧺", Rect2(r.position, Vector2(ICOON_W * cel, r.size.y)), fs, KL_KRIJT)
		var w := (r.size.x - ICOON_W * cel) / float(kast.size())
		for i in kast.size():
			var k: Dictionary = kast[i]
			_tekst(font, "%s %d" % [k["icoon"], int(k["heb"])],
				Rect2(Vector2(r.position.x + ICOON_W * cel + w * i, y), Vector2(w, r.size.y)), fs,
				KL_KRIJT)

func _tekst(font: Font, t: String, vak: Rect2, fs: int, kl: Color) -> void:
	if font == null or t.is_empty():
		return
	fs = maxi(8, fs)
	var m := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var pos := Vector2(vak.position.x + (vak.size.x - m.x) * 0.5,
		vak.position.y + (vak.size.y + font.get_ascent(fs) - font.get_descent(fs)) * 0.5)
	draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, kl)
