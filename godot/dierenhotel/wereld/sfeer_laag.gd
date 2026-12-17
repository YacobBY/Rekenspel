extends Node2D
## The layer that draws `World.sfeer` (`wereld/sfeer.gd`) over the room: small
## squares like the particles of `wereld/voor.gd`, a butterfly as two wings
## and a body, a note as a head and a stem, a falling star with its tail.  It
## redraws only itself, and only when the sfeer moved.

var _versie := -1
const GROOT := 2.0     ## a particle of size 1 is two voxels wide: one was lost on a tablet

func _process(_delta: float) -> void:
	var v: int = World.sfeer.versie
	if v != _versie:
		_versie = v
		queue_redraw()

func _draw() -> void:
	var sf: WereldSfeer = World.sfeer
	if not sf.aan:
		return
	if sf.avond_alfa > 0.0 and not World.nacht_kamer():
		# dusk: a soft blue-violet over the whole room, under the particles
		draw_rect(get_viewport_rect(), Color(0.24, 0.2, 0.45, 0.2 * sf.avond_alfa))
	if sf.regen_alfa > 0.0:
		# a grey, wet day — or a pale, snowy one
		var lucht := Color(0.85, 0.9, 1.0, 0.12) if sf.winter else Color(0.35, 0.42, 0.5, 0.14)
		lucht.a *= sf.regen_alfa
		draw_rect(get_viewport_rect(), lucht)
	if sf.deeltjes.is_empty():
		return
	var g := float(World.schaal()["g"])
	for q in sf.deeltjes:
		var kl: Color = q["c"]
		kl.a = sf.alfa(q)
		if kl.a <= 0.01:
			continue
		var p := World.scherm(float(q["x"]), float(q["z"]), float(q["y"]))
		var m := maxf(3.0, roundf(float(q["s"]) * g * GROOT))
		match str(q["soort"]):
			"vlinder":
				var lijf := Color("#5A4A40", kl.a)
				if sf.vleugel_open(q):
					draw_rect(Rect2(p + Vector2(-m * 1.5, -m), Vector2(m * 1.4, m * 1.4)), kl)
					draw_rect(Rect2(p + Vector2(m * 0.1, -m), Vector2(m * 1.4, m * 1.4)), kl)
				else:
					draw_rect(Rect2(p + Vector2(-m * 0.8, -m * 1.4), Vector2(m * 0.7, m * 1.6)), kl)
					draw_rect(Rect2(p + Vector2(m * 0.1, -m * 1.4), Vector2(m * 0.7, m * 1.6)), kl)
				draw_rect(Rect2(p + Vector2(-m * 0.1, -m * 1.2), Vector2(maxf(1.0, m * 0.3), m * 1.6)), lijf)
			"vogel":
				# a far bird: a little "v" that beats its wings
				var k := maxf(2.0, roundf(m * 0.5))
				var op := sf.vleugel_open(q)
				var dy := -k if op else 0.0
				draw_rect(Rect2(p + Vector2(-2.0 * k, dy), Vector2(k, k)), kl)
				draw_rect(Rect2(p + Vector2(-k, 0), Vector2(k, k)), kl)
				draw_rect(Rect2(p + Vector2(0, k * 0.5), Vector2(k, k)), kl)
				draw_rect(Rect2(p + Vector2(k, 0), Vector2(k, k)), kl)
				draw_rect(Rect2(p + Vector2(2.0 * k, dy), Vector2(k, k)), kl)
			"bij":
				# yellow and black, with a white blur of wings
				var k := maxf(2.0, roundf(m * 0.6))
				draw_rect(Rect2(p, Vector2(k, k)), kl)
				draw_rect(Rect2(p + Vector2(k, 0), Vector2(k, k)), Color("#3A3030", kl.a))
				draw_rect(Rect2(p + Vector2(k * 2.0, 0), Vector2(k, k)), kl)
				if sf.vleugel_open(q):
					draw_rect(Rect2(p + Vector2(k, -k), Vector2(k, k)), Color(1, 1, 1, kl.a * 0.7))
			"noot":
				draw_rect(Rect2(p, Vector2(m * 1.2, m)), kl)
				draw_rect(Rect2(p + Vector2(m * 0.9, -m * 2.2), Vector2(maxf(1.0, m * 0.35), m * 2.4)), kl)
			"ster":
				for k in 6:
					var staart := kl
					staart.a *= 1.0 - k / 6.0
					var terug := Vector2(-3.5, -1.0) * float(k) * g * 1.2
					draw_rect(Rect2(p + terug, Vector2(m, m)), staart)
			"vuurvlieg":
				var gloed := kl
				gloed.a *= 0.25
				draw_rect(Rect2(p - Vector2(m, m), Vector2(m * 3.0, m * 3.0)), gloed)
				draw_rect(Rect2(p, Vector2(m, m)), kl)
			"bubbel":
				# a ring with a white glint, not a block
				var d := maxf(1.0, roundf(m * 0.3))
				var o := p - Vector2(m, m) * 0.5
				draw_rect(Rect2(o + Vector2(d, 0), Vector2(m - 2 * d, d)), kl)
				draw_rect(Rect2(o + Vector2(d, m - d), Vector2(m - 2 * d, d)), kl)
				draw_rect(Rect2(o + Vector2(0, d), Vector2(d, m - 2 * d)), kl)
				draw_rect(Rect2(o + Vector2(m - d, d), Vector2(d, m - 2 * d)), kl)
				draw_rect(Rect2(o + Vector2(d * 1.5, d * 1.5), Vector2(d, d)), Color(1, 1, 1, kl.a))
			"regen":
				# a streak, thin and long
				draw_rect(Rect2(p, Vector2(maxf(2.0, m * 0.4), m * 3.6)), kl)
			"plas":
				# a little splash: a flat ring on the floor
				var w := m * 1.6
				draw_rect(Rect2(p + Vector2(-w * 0.5, 0), Vector2(w, maxf(1.0, m * 0.3))), kl)
			"hart":
				# a pixel heart: two bumps and a point, 3 × 3 blocks of m/2
				var k := maxf(2.0, roundf(m * 0.5))
				for v in [Vector2(0, 0), Vector2(2, 0), Vector2(0, 1), Vector2(1, 1), Vector2(2, 1), Vector2(1, 2)]:
					draw_rect(Rect2(p + (v - Vector2(1.5, 1.5)) * k, Vector2(k, k)), kl)
			"munt":
				# a gold coin: a round-ish disc of blocks with a dark rim and a glint
				var k := maxf(2.0, roundf(m * 0.55))
				var rand := Color("#B07A1E", kl.a)
				for v in [Vector2(1, 0), Vector2(2, 0), Vector2(0, 1), Vector2(3, 1),
						Vector2(0, 2), Vector2(3, 2), Vector2(1, 3), Vector2(2, 3)]:
					draw_rect(Rect2(p + (v - Vector2(2, 2)) * k, Vector2(k, k)), rand)
				draw_rect(Rect2(p + Vector2(-1, -1) * k, Vector2(k * 2.0, k * 2.0)), kl)
				draw_rect(Rect2(p + Vector2(-1, -1) * k, Vector2(k, k)), Color(1, 1, 0.9, kl.a))
			"confetti":
				# a paper strip that turns over: wide, then thin
				var breed := m * (0.4 + 0.8 * absf(sin(float(q["t"]) * 0.35 + float(q["fase"]))))
				draw_rect(Rect2(p - Vector2(breed, m) * 0.5, Vector2(breed, m)), kl)
			"wolk":
				# a flat isometric ellipse on the floor, 50 × 34 voxels
				var punten := PackedVector2Array()
				for k in 20:
					var h := TAU * k / 20.0
					punten.append(World.scherm(float(q["x"]) + cos(h) * 25.0,
						float(q["z"]) + sin(h) * 17.0, 0.0))
				draw_colored_polygon(punten, kl)
			"glans":
				draw_rect(Rect2(p + Vector2(-m, 0), Vector2(m * 3.0, maxf(1.0, m * 0.6))), kl)
			_:
				draw_rect(Rect2(p - Vector2(m, m) * 0.5, Vector2(m, m)), kl)
