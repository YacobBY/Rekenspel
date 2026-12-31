extends BordSpel
## De tonnentoren 🥁 — Circus (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-tonnen.md`).  SHELL: a stand-in, still to build.

const Beurt := preload("res://games/tonnen/beurt.gd")

func spel_def() -> Dictionary:
	return {"id": "tonnen", "naam": "De tonnentoren", "kamer": "circus", "obj": "circus_ding",
		"icoon": "🥁", "label": "Tonnentoren", "taak": "Bouw de toren van tonnen", "hoog": 30}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	return TonnenBord.new()

func gast_plek() -> Vector2:
	return Vector2(64, 56)
