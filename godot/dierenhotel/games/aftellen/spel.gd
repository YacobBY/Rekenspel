extends BordSpel
## Aftellen maar! 🚀 — Raketbasis (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-aftellen.md`).  SHELL: a stand-in, still to build.

const Beurt := preload("res://games/aftellen/beurt.gd")

func spel_def() -> Dictionary:
	return {"id": "aftellen", "naam": "Aftellen maar!", "kamer": "raketbasis", "obj": "raketbasis_ding",
		"icoon": "🚀", "label": "Aftellen", "taak": "Tel af voor de raket", "hoog": 30}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	return AftellenBord.new()

func gast_plek() -> Vector2:
	return Vector2(66, 60)
