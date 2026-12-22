class_name KnikkersBord
extends Control
## The marble collection LARGE and seen from the front, while De
## knikkerverzameling runs (the way `groei` brings its stick forward with
## `GroeiBord`).  On the rug in kamer 1 the collection is a few voxels; this
## draws it neatly on a shelf:
##   boxes of 100 (groep 5; a cardboard box with "100" on its label), tubes of
##   10 (a glass tube with a cap and "10" on its label — the marbles inside are
##   one colour, NOT ten countable ones) and loose marbles in a dish, in rows of
##   five.
##   From card 2 on the total of card 1 stands on a tag over the collection
##   (it was the answer just given), and on the right: an arrow and what comes
##   in (tubes, boxes, loose marbles, drawn the same way) or a friend's bag
##   that goes out, with its number on it ("9", "10", "100").
##   After the last right answer the right side becomes a NEW golden box and the
##   collection rolls into it in a few steps (`rol` 0 … ROL_N).  At "af" the
##   game takes the board away (the end card needs the frame); drawn on its
##   own the shut box carries the new total.
##
## Not a button: a tap goes through it.  `Hits` puts it down (`kind: "eigen"`);
## its size it asks the game at every placement (`meet`).

const KL_PAPIER := Color("#FFF7EC")
const KL_PAPIER_D := Color("#E8DCCB")
const KL_PLANK := Color("#E2C094")
const KL_PLANK_D := Color("#C9A57A")
const KL_DOOS := Color("#D8B48A")
const KL_DOOS_D := Color("#BF976A")
const KL_GLAS := Color("#EAF6FB")
const KL_GLAS_RAND := Color("#9CC3D6")
const KL_DOP := Color("#7D9CC4")
const KL_SCHAAL := Color("#F3E6F0")
const KL_SCHAAL_D := Color("#D9C2D3")
const KL_ZAK := Color("#B9D7A8")
const KL_ZAK_D := Color("#93B982")
const KL_KIST := Color("#F2C14E")
const KL_KIST_D := Color("#D9A72F")
const KL_BORD := Color("#FFFDF6")
const KL_INKT := Color("#4A3B33")
const KL_PIJL := Color("#9C8B7E")
const KL_SCHADUW := Color(0.29, 0.231, 0.2, 0.16)
const KNIKKERS := [Color("#7FC4EA"), Color("#F28B82"), Color("#86C98E"), Color("#F7D26A"),
	Color("#B79CE0")]

## In units (u):
const PAD := 0.3
const TAG_H := 0.62          ## the row of the tag over the collection
const VOET := 0.28           ## the shelf's edge under everything
const GAT := 0.42            ## between two sections
const DOOS_W := 1.2
const DOOS_H := 1.15
const DOOS_GAT := 0.14
const DOOS_RIJ := 3
const KOKER_W := 0.56
const KOKER_H := 2.3
const KOKER_GAT := 0.16
const KOKER_RIJ := 5
const KNIKKER_R := 0.21
const KNIKKER_P := 0.52
const KNIKKER_RIJ := 5
const SCHAAL_PAD := 0.18
const PIJL_W := 0.9
const ZAK_W := 1.5
const ZAK_H := 1.7
const KIST_W := 2.3
const KIST_H := 1.8
const ROL_N := 5
## On an upright phone (`Ui.staand`, 2026-12-22) the board of card 2 is a small
## CUPBOARD: the collection on the top shelf, what comes in or goes out on the
## shelf under it with an arrow up or down.  Side by side in 350 units the
## marbles were 8 units wide and the "10" on a tube could not be read.
const VAK_GAT := 0.3         ## air between the top shelf and what stands under it
const PIJL_OP_W := 0.8       ## the upright arrow
const LETTER_STAAND := 12.0  ## no number under this there

var p: Dictionary = {}
var meet: Callable = Callable()
var _font: Font = null

func _init() -> void:
	name = "KnikkersBord"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

## Show this (`spel.gd:bord_params`): band, dozen, kokers, los, totaal, soort,
## bij_dozen, bij_kokers, bij_los, weg, uitkomst, stap, rol.
func zet(params: Dictionary) -> void:
	p = params.duplicate(true)
	queue_redraw()

# ------------------------------------------------------------------ layout

static func _stap(q: Dictionary) -> String:
	return str(q.get("stap", "v1"))

static func _rij(n: int, per: int) -> Vector2i:
	if n <= 0:
		return Vector2i.ZERO
	@warning_ignore("integer_division")
	return Vector2i(mini(per, n), (n + per - 1) / per)

static func _maat_dozen(n: int) -> Vector2:
	var r := _rij(n, DOOS_RIJ)
	if r.x == 0:
		return Vector2.ZERO
	return Vector2(r.x * DOOS_W + (r.x - 1) * DOOS_GAT, r.y * DOOS_H + (r.y - 1) * DOOS_GAT)

static func _maat_kokers(n: int) -> Vector2:
	var r := _rij(n, KOKER_RIJ)
	if r.x == 0:
		return Vector2.ZERO
	return Vector2(r.x * KOKER_W + (r.x - 1) * KOKER_GAT, r.y * KOKER_H + (r.y - 1) * KOKER_GAT)

static func _maat_los(n: int) -> Vector2:
	var r := _rij(n, KNIKKER_RIJ)
	if r.x == 0:
		return Vector2.ZERO
	return Vector2(r.x * KNIKKER_P + 2.0 * SCHAAL_PAD, r.y * KNIKKER_P + 2.0 * SCHAAL_PAD)

## One group (boxes, tubes, loose ones) as sections side by side, bottom on
## `bodem`, starting at x `x0`; appends its items and returns the width.
static func _groep(items: Array, x0: float, bodem: float, dozen: int, kokers: int, los: int,
		groep: String) -> float:
	var x := x0
	var eerste := true
	for deel in [["doos", dozen], ["koker", kokers], ["los", los]]:
		var n: int = deel[1]
		if n <= 0:
			continue
		if not eerste:
			x += GAT
		eerste = false
		match str(deel[0]):
			"doos":
				var m := _maat_dozen(n)
				for i in n:
					@warning_ignore("integer_division")
					var rij := i / DOOS_RIJ
					var kol := i % DOOS_RIJ
					var y := bodem - (rij + 1) * DOOS_H - rij * DOOS_GAT
					items.append({"soort": "doos", "groep": groep, "i": i,
						"r": Rect2(x + kol * (DOOS_W + DOOS_GAT), y, DOOS_W, DOOS_H)})
				x += m.x
			"koker":
				var m := _maat_kokers(n)
				for i in n:
					@warning_ignore("integer_division")
					var rij := i / KOKER_RIJ
					var kol := i % KOKER_RIJ
					var y := bodem - (rij + 1) * KOKER_H - rij * KOKER_GAT
					items.append({"soort": "koker", "groep": groep, "i": i,
						"r": Rect2(x + kol * (KOKER_W + KOKER_GAT), y, KOKER_W, KOKER_H)})
				x += m.x
			"los":
				var m := _maat_los(n)
				items.append({"soort": "schaal", "groep": groep, "i": 0,
					"r": Rect2(x, bodem - m.y, m.x, m.y)})
				for i in n:
					@warning_ignore("integer_division")
					var rij := i / KNIKKER_RIJ
					var kol := i % KNIKKER_RIJ
					var c := Vector2(x + SCHAAL_PAD + (kol + 0.5) * KNIKKER_P,
						bodem - m.y + SCHAAL_PAD + (rij + 0.5) * KNIKKER_P)
					items.append({"soort": "knikker", "groep": groep, "i": i,
						"r": Rect2(c - Vector2(KNIKKER_R, KNIKKER_R), Vector2(KNIKKER_R, KNIKKER_R) * 2.0)})
				x += m.x
	return x - x0

static func _hoog(dozen: int, kokers: int, los: int) -> float:
	return maxf(_maat_dozen(dozen).y, maxf(_maat_kokers(kokers).y, _maat_los(los).y))

## Does this board stand as a cupboard of two shelves (see `VAK_GAT`)?
static func stapel(q: Dictionary) -> bool:
	return Ui.staand() and _stap(q) in ["v2", "rol"]

## The two shelves of the cupboard, in the shape `opbouw` returns; `bodem2` is
## the lower shelf.
static func _opbouw_stapel(q: Dictionary, weg: bool) -> Dictionary:
	var dz := int(q.get("dozen", 0))
	var kk := int(q.get("kokers", 0))
	var ll := int(q.get("los", 0))
	var bdz := int(q.get("bij_dozen", 0))
	var bkk := int(q.get("bij_kokers", 0))
	var bll := int(q.get("bij_los", 0))
	var proef: Array = []
	var eigen_w := _groep(proef, 0.0, 0.0, dz, kk, ll, "eigen")
	var eigen_h := _hoog(dz, kk, ll)
	var gift_w := ZAK_W if weg else _groep(proef, 0.0, 0.0, bdz, bkk, bll, "bij")
	var gift_h := ZAK_H if weg else _hoog(bdz, bkk, bll)
	var onder_w := PIJL_OP_W + GAT + gift_w
	# the same size while the collection rolls into the new box
	var w := maxf(eigen_w, maxf(onder_w, KIST_W))
	var bodem := PAD + TAG_H + eigen_h
	var bodem2 := bodem + VOET + VAK_GAT + maxf(gift_h, KIST_H)
	var items: Array = []
	var ex := PAD + (w - eigen_w) * 0.5
	_groep(items, ex, bodem, dz, kk, ll, "eigen")
	var kist := Rect2()
	if _stap(q) == "rol":
		kist = Rect2(PAD + (w - KIST_W) * 0.5, bodem2 - KIST_H, KIST_W, KIST_H)
		items.append({"soort": "kist", "groep": "kist", "i": 0, "r": kist})
	else:
		var ox := PAD + (w - onder_w) * 0.5
		var ph := minf(1.3, maxf(gift_h, KIST_H) - 0.1)
		items.append({"soort": "pijl_op", "groep": "weg" if weg else "bij", "i": 0,
			"r": Rect2(ox, bodem2 - ph - 0.1, PIJL_OP_W, ph)})
		var gx := ox + PIJL_OP_W + GAT
		if weg:
			items.append({"soort": "zak", "groep": "weg", "i": 0,
				"r": Rect2(gx, bodem2 - ZAK_H, ZAK_W, ZAK_H)})
		else:
			_groep(items, gx, bodem2, bdz, bkk, bll, "bij")
	return {"maat": Vector2(w + 2.0 * PAD, bodem2 + VOET + PAD), "items": items,
		"eigen": Rect2(ex, bodem - eigen_h, eigen_w, eigen_h), "kist": kist, "bodem": bodem,
		"bodem2": bodem2}

## Everything on the board in units, top-left of the panel at (0, 0):
## {maat: Vector2, items: [{soort, groep, i, r}], eigen: Rect2 (the collection),
## kist: Rect2 or none}.
static func opbouw(q: Dictionary) -> Dictionary:
	var stap := _stap(q)
	var weg := str(q.get("soort", "")) in [KnikkersBeurt.WEG, KnikkersBeurt.KOKER_WEG,
		KnikkersBeurt.DOOS_WEG]
	var dz := int(q.get("dozen", 0))
	var kk := int(q.get("kokers", 0))
	var ll := int(q.get("los", 0))
	var bdz := int(q.get("bij_dozen", 0))
	var bkk := int(q.get("bij_kokers", 0))
	var bll := int(q.get("bij_los", 0))
	if stap == "af":
		# everything has rolled in: only the new box with its total, a small
		# board that leaves room for the end card
		var k := Rect2(PAD, PAD + TAG_H, KIST_W, KIST_H)
		return {"maat": Vector2(KIST_W + 2.0 * PAD, PAD + TAG_H + KIST_H + VOET + PAD),
			"items": [{"soort": "kist", "groep": "kist", "i": 0, "r": k}],
			"eigen": Rect2(), "kist": k, "bodem": k.end.y}
	if stapel(q):
		return _opbouw_stapel(q, weg)
	var hoog := _hoog(dz, kk, ll)
	# card 1 has nothing on the right, no tag and no new box yet: no empty band
	# over the collection, it stands in the middle of the board (speeltest
	# 2026-12-17)
	var tag := 0.0 if stap == "v1" else TAG_H
	if stap != "v1":
		if weg:
			hoog = maxf(hoog, ZAK_H)
		else:
			hoog = maxf(hoog, _hoog(bdz, bkk, bll))
		hoog = maxf(hoog, KIST_H)
	var bodem := PAD + tag + hoog
	var items: Array = []
	var x := PAD
	var w := _groep(items, x, bodem, dz, kk, ll, "eigen")
	var eigen := Rect2(x, bodem - _hoog(dz, kk, ll), w, _hoog(dz, kk, ll))
	x += w
	# the right side: what comes in or goes out, or the new box — one width
	var gift_w := ZAK_W
	if not weg:
		var proef: Array = []
		gift_w = _groep(proef, 0.0, 0.0, bdz, bkk, bll, "bij")
	# card 1 has nothing on the right: the board is smaller and its cells larger
	var rechts := 0.0 if stap == "v1" else maxf(GAT + PIJL_W + GAT + gift_w, GAT + KIST_W)
	var kist := Rect2()
	if stap in ["rol", "af"]:
		kist = Rect2(x + rechts - KIST_W, bodem - KIST_H, KIST_W, KIST_H)
		items.append({"soort": "kist", "groep": "kist", "i": 0, "r": kist})
	elif stap == "v2":
		var px := x + GAT
		var pijl := Rect2(px, bodem - hoog * 0.55 - 0.3, PIJL_W, 0.6)
		items.append({"soort": "pijl", "groep": "weg" if weg else "bij", "i": 0, "r": pijl})
		var gx := px + PIJL_W + GAT
		if weg:
			items.append({"soort": "zak", "groep": "weg", "i": 0,
				"r": Rect2(gx, bodem - ZAK_H, ZAK_W, ZAK_H)})
		else:
			_groep(items, gx, bodem, bdz, bkk, bll, "bij")
	x += rechts
	return {"maat": Vector2(x + PAD, bodem + VOET + PAD), "items": items, "eigen": eigen,
		"kist": kist, "bodem": bodem}

## What the board shows in numbers now — the test reads this to prove nothing
## gives an answer away before its tap: {getallen: [...], los_te_tellen: n}.
static func inhoud(q: Dictionary) -> Dictionary:
	var stap := _stap(q)
	var getallen: Array[int] = []
	var o := opbouw(q)
	for it in o["items"]:
		match str(it["soort"]):
			"doos":
				if not getallen.has(100):
					getallen.append(100)
			"koker":
				if not getallen.has(10):
					getallen.append(10)
			"zak":
				getallen.append(int(q.get("weg", 0)))
	if stap != "v1":
		getallen.append(int(q.get("totaal", 0)))
	if stap == "af":
		getallen.append(int(q.get("uitkomst", 0)))
	return {"getallen": getallen}

## The size of the board in units for these params.
static func cellen(q: Dictionary) -> Vector2:
	return opbouw(q)["maat"]

static func maat_bij(cel: float, q: Dictionary) -> Vector2:
	return (cellen(q) * cel).floor()

# ------------------------------------------------------------------ tekenen

func _draw() -> void:
	if size.x < 16.0 or size.y < 16.0 or p.is_empty():
		return
	var c := cellen(p)
	var u := minf(size.x / c.x, size.y / c.y)
	var heel := Rect2(Vector2.ZERO, size)
	draw_style_box(_vlak(KL_SCHADUW, u * 0.3), heel.grow_individual(0, 0, 0, u * 0.08))
	draw_style_box(_vlak(KL_PAPIER_D, u * 0.28), heel)
	draw_style_box(_vlak(KL_PAPIER, u * 0.24), heel.grow_individual(0, 0, 0, -u * 0.08))
	var o0 := (size - c * u) * 0.5
	var o := opbouw(p)
	var f := _lettertype()
	var bodem: float = o["bodem"]
	# the shelf
	var plank := Rect2(o0 + Vector2(PAD * 0.5, bodem) * u, Vector2(c.x - PAD, VOET) * u)
	var planken: Array[Rect2] = [plank]
	if o.has("bodem2"):
		planken.append(Rect2(o0 + Vector2(PAD * 0.5, float(o["bodem2"])) * u, plank.size))
	for pl in planken:
		draw_style_box(_vlak(KL_PLANK, u * 0.08), pl)
		draw_rect(Rect2(pl.position, Vector2(pl.size.x, maxf(2.0, u * 0.06))), KL_PLANK_D)
	var stap := _stap(p)
	var rol := clampi(int(p.get("rol", 0)), 0, ROL_N)
	var t := 1.0 if stap == "af" else (float(rol) / float(ROL_N) if stap == "rol" else 0.0)
	var kist: Rect2 = o["kist"]
	var doel := (kist.get_center() if kist.size.x > 0.0 else Vector2.ZERO)
	# the new box first (behind what rolls into it)
	for it in o["items"]:
		if str(it["soort"]) == "kist":
			_kist(f, _schaal(it["r"], o0, u), u, t, stap == "af")
	for it in o["items"]:
		var r: Rect2 = it["r"]
		var soort := str(it["soort"])
		if soort == "kist":
			continue
		var a := 1.0
		if str(it["groep"]) == "eigen" and t > 0.0:
			if t >= 1.0:
				continue
			# rolling to the new box: along the shelf, smaller, fading
			var m := r.get_center().lerp(doel, t)
			r = Rect2(m - r.size * (1.0 - 0.5 * t) * 0.5, r.size * (1.0 - 0.5 * t))
			a = 1.0 - 0.7 * t
		var s := _schaal(r, o0, u)
		match soort:
			"doos":
				_doos(f, s, u, a)
			"koker":
				_koker(f, s, u, int(it["i"]), a)
			"schaal":
				if t <= 0.0 or str(it["groep"]) != "eigen":
					draw_style_box(_vlak(Color(KL_SCHAAL_D, a), u * 0.22), s.grow(1.5))
					draw_style_box(_vlak(Color(KL_SCHAAL, a), u * 0.2), s)
			"knikker":
				_knikker(s.get_center(), s.size.x * 0.5, KNIKKERS[int(it["i"]) % KNIKKERS.size()], a)
			"pijl":
				_pijl(s, u, str(it["groep"]) == "bij")
			"pijl_op":
				_pijl_op(s, u, str(it["groep"]) == "bij")
			"zak":
				_zak(f, s, u, str(int(p.get("weg", 0))))
	# the tag over the collection: the total of card 1 (already answered)
	if stap in ["v2", "rol"]:
		var eigen: Rect2 = o["eigen"]
		var fs := clampf(u * (0.5 if Ui.staand() else 0.36), 11.0, 28.0)
		var tw := maxf(1.4, 0.5 + 0.3 * float(str(int(p.get("totaal", 0))).length())) * u
		var tr := Rect2(Vector2(o0.x + eigen.get_center().x * u - tw * 0.5, o0.y + (PAD + 0.06) * u),
			Vector2(tw, (TAG_H - 0.16) * u))
		var a2 := 1.0 - t
		draw_style_box(_vlak(Color(KL_PIJL, 0.5 * a2), tr.size.y * 0.3), tr.grow(1.5))
		draw_style_box(_vlak(Color(KL_BORD, a2), tr.size.y * 0.3), tr)
		_tekst(f, str(int(p.get("totaal", 0))), tr, fs, Color(KL_INKT, a2))

func _schaal(r: Rect2, o0: Vector2, u: float) -> Rect2:
	return Rect2(o0 + r.position * u, r.size * u)

## A cardboard box of a hundred: a flap strip on top, "100" on a white label.
func _doos(f: Font, r: Rect2, u: float, a: float) -> void:
	draw_style_box(_vlak(Color(KL_DOOS_D, a), u * 0.08), r.grow(1.0))
	draw_style_box(_vlak(Color(KL_DOOS, a), u * 0.08), r)
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.18)), Color(KL_DOOS_D, a))
	var lab := Rect2(r.position + Vector2(r.size.x * 0.14, r.size.y * 0.34),
		Vector2(r.size.x * 0.72, r.size.y * 0.5))
	var fs := clampf(lab.size.y * 0.8, 10.0, 30.0)
	if Ui.staand():
		# the whole front is the label: the number is what is read here
		lab = Rect2(r.position + Vector2(r.size.x * 0.06, r.size.y * 0.3), r.size * Vector2(0.88, 0.58))
		fs = clampf(minf(lab.size.y * 0.8, lab.size.x * 0.5), LETTER_STAAND, 30.0)
	draw_style_box(_vlak(Color(KL_BORD, a), u * 0.08), lab)
	_tekst(f, "100", lab, fs, Color(KL_INKT, a))

## A glass tube of ten: one colour of marbles inside (not ten to count), a cap,
## "10" on a white label band.
func _koker(f: Font, r: Rect2, u: float, i: int, a: float) -> void:
	var kl: Color = KNIKKERS[i % KNIKKERS.size()]
	draw_style_box(_vlak(Color(KL_GLAS_RAND, a), r.size.x * 0.45), r.grow(1.5))
	draw_style_box(_vlak(Color(KL_GLAS, a), r.size.x * 0.45), r)
	var binnen := r.grow_individual(-r.size.x * 0.16, -r.size.y * 0.1, -r.size.x * 0.16, -r.size.x * 0.16)
	draw_style_box(_vlak(Color(kl.lightened(0.15), a), binnen.size.x * 0.45), binnen)
	draw_rect(Rect2(binnen.position + Vector2(binnen.size.x * 0.15, binnen.size.y * 0.05),
		Vector2(binnen.size.x * 0.18, binnen.size.y * 0.85)), Color(1, 1, 1, 0.35 * a))
	var dop := Rect2(r.position + Vector2(-r.size.x * 0.06, -r.size.y * 0.02),
		Vector2(r.size.x * 1.12, r.size.y * 0.12))
	draw_style_box(_vlak(Color(KL_DOP, a), u * 0.05), dop)
	var lab := Rect2(Vector2(r.position.x - r.size.x * 0.08, r.position.y + r.size.y * 0.4),
		Vector2(r.size.x * 1.16, r.size.y * 0.24))
	draw_style_box(_vlak(Color(KL_BORD, a), u * 0.05), lab)
	_tekst(f, "10", lab, clampf(minf(lab.size.y * 0.78, lab.size.x * 0.62),
		LETTER_STAAND if Ui.staand() else 10.0, 26.0),
		Color(KL_INKT, a))

func _knikker(c: Vector2, r: float, kl: Color, a: float) -> void:
	draw_circle(c, r, Color(kl.darkened(0.25), a))
	draw_circle(c, r * 0.84, Color(kl, a))
	draw_circle(c + Vector2(-r * 0.3, -r * 0.3), r * 0.26, Color(1, 1, 1, 0.75 * a))

## The arrow between the collection and what comes in (pointing left, into the
## collection) or goes out (pointing right, to the bag).
func _pijl(r: Rect2, u: float, naar_links: bool) -> void:
	var y := r.get_center().y
	var dik := maxf(3.0, u * 0.12)
	var punt := u * 0.28
	var a := Vector2(r.position.x, y)
	var b := Vector2(r.end.x, y)
	if naar_links:
		draw_line(b, a + Vector2(punt, 0), KL_PIJL, dik)
		draw_colored_polygon(PackedVector2Array([a, a + Vector2(punt, -punt), a + Vector2(punt, punt)]), KL_PIJL)
	else:
		draw_line(a, b - Vector2(punt, 0), KL_PIJL, dik)
		draw_colored_polygon(PackedVector2Array([b, b - Vector2(punt, punt), b - Vector2(punt, -punt)]), KL_PIJL)

## The arrow between the two shelves of the cupboard: up into the collection, or
## down out of it.
func _pijl_op(r: Rect2, u: float, omhoog: bool) -> void:
	var x := r.get_center().x
	var dik := maxf(3.0, u * 0.14)
	var punt := u * 0.36
	var van := r.end.y if omhoog else r.position.y
	var naar := r.position.y if omhoog else r.end.y
	var kant := -1.0 if omhoog else 1.0
	draw_line(Vector2(x, van), Vector2(x, naar - kant * punt), KL_PIJL, dik)
	draw_colored_polygon(PackedVector2Array([Vector2(x, naar), Vector2(x - punt, naar - kant * punt),
		Vector2(x + punt, naar - kant * punt)]), KL_PIJL)

## A friend's bag that goes out, its number on a label.
func _zak(f: Font, r: Rect2, u: float, t: String) -> void:
	var lijf := Rect2(r.position + Vector2(0, r.size.y * 0.22), Vector2(r.size.x, r.size.y * 0.78))
	draw_style_box(_vlak(KL_ZAK_D, u * 0.4), lijf.grow(1.5))
	draw_style_box(_vlak(KL_ZAK, u * 0.4), lijf)
	var hals := Rect2(r.position + Vector2(r.size.x * 0.32, r.size.y * 0.04), Vector2(r.size.x * 0.36, r.size.y * 0.22))
	draw_style_box(_vlak(KL_ZAK, u * 0.1), hals)
	draw_rect(Rect2(hals.position + Vector2(-u * 0.05, hals.size.y * 0.75), Vector2(hals.size.x + u * 0.1, u * 0.08)), KL_ZAK_D)
	var lab := Rect2(lijf.position + Vector2(lijf.size.x * 0.12, lijf.size.y * 0.28),
		Vector2(lijf.size.x * 0.76, lijf.size.y * 0.42))
	draw_style_box(_vlak(KL_BORD, u * 0.1), lab)
	_tekst(f, t, lab, clampf(lab.size.y * (0.95 if Ui.staand() else 0.75), 11.0, 34.0), KL_INKT)

## The new golden box: its lid open, it fills while the collection rolls in
## (t 0 … 1); at the end it is shut and carries the new total.
func _kist(f: Font, r: Rect2, u: float, t: float, af: bool) -> void:
	var lijf := Rect2(r.position + Vector2(0, r.size.y * 0.3), Vector2(r.size.x, r.size.y * 0.7))
	if not af:
		var deksel := Rect2(r.position + Vector2(r.size.x * 0.04, 0), Vector2(r.size.x * 0.92, r.size.y * 0.28))
		draw_style_box(_vlak(KL_KIST_D, u * 0.08), deksel)
	draw_style_box(_vlak(KL_KIST_D, u * 0.1), lijf.grow(1.5))
	draw_style_box(_vlak(KL_KIST, u * 0.1), lijf)
	# marbles heaping up over the rim
	var n := int(round(t * 7.0))
	for i in n:
		var c := Vector2(lijf.position.x + lijf.size.x * (0.18 + 0.11 * float(i)),
			lijf.position.y - u * 0.05 - u * 0.12 * float(i % 2))
		_knikker(c, u * 0.17, KNIKKERS[i % KNIKKERS.size()], 1.0)
	if af:
		draw_rect(Rect2(lijf.position, Vector2(lijf.size.x, maxf(2.0, u * 0.12))), KL_KIST_D)
		var lab := Rect2(lijf.position + Vector2(lijf.size.x * 0.14, lijf.size.y * 0.3),
			Vector2(lijf.size.x * 0.72, lijf.size.y * 0.46))
		draw_style_box(_vlak(KL_BORD, u * 0.1), lab)
		_tekst(f, str(int(p.get("uitkomst", 0))), lab, clampf(lab.size.y * 0.75, 11.0, 34.0), KL_INKT)
		for i in 6:
			var hoek := TAU * float(i) / 6.0 + 0.3
			draw_circle(r.get_center() + Vector2(cos(hoek), sin(hoek)) * r.size.x * 0.62, u * 0.07, KL_KIST)

func _lettertype() -> Font:
	if _font == null:
		_font = UiThema.laad_font(true)
		if _font == null:
			_font = ThemeDB.fallback_font
	return _font

func _tekst(f: Font, t: String, r: Rect2, hoog: float, kl := KL_INKT,
		uitlijn := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if f == null:
		return
	var maat := maxi(10, int(hoog))
	var asc := f.get_ascent(maat)
	var desc := f.get_descent(maat)
	var y := r.position.y + (r.size.y + asc - desc) * 0.5
	draw_string(f, Vector2(r.position.x, y), t, uitlijn, r.size.x, maat, kl)

func _vlak(kl: Color, hoek: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = kl
	s.set_corner_radius_all(int(hoek))
	s.anti_aliasing = true
	return s
