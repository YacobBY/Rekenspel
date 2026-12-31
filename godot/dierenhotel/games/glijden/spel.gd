extends BordSpel
## Glijden maar! 🛟 — Glijbaan (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-glijden.md`).  SHELL: a stand-in, still to build.

const Beurt := preload("res://games/glijden/beurt.gd")

func spel_def() -> Dictionary:
	return {"id": "glijden", "naam": "Glijden maar!", "kamer": "glijbaan", "obj": "glijbaan_ding",
		"icoon": "🛟", "label": "Glijden", "taak": "Glij van de hoge glijbaan", "hoog": 30}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	return GlijdenBord.new()

func gast_plek() -> Vector2:
	return Vector2(62, 56)
