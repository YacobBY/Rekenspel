extends BordSpel
## Het peilglas 💧 — Aquarium (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-peilglas.md`).  SHELL: a stand-in, still to build.

const Beurt := preload("res://games/peilglas/beurt.gd")

func spel_def() -> Dictionary:
	return {"id": "peilglas", "naam": "Het peilglas", "kamer": "aquarium", "obj": "aquarium_ding",
		"icoon": "💧", "label": "Peilglas", "taak": "Vul het glas voor de vissen", "hoog": 30}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	return PeilglasBord.new()

func gast_plek() -> Vector2:
	return Vector2(68, 54)
