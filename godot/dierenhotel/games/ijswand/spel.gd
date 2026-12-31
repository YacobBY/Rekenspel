extends BordSpel
## De ijswand 🧗 — Berghut (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-ijswand.md`).  SHELL: a stand-in, still to build.

const Beurt := preload("res://games/ijswand/beurt.gd")

func spel_def() -> Dictionary:
	return {"id": "ijswand", "naam": "De ijswand", "kamer": "berghut", "obj": "berghut_ding",
		"icoon": "🧗", "label": "IJswand", "taak": "Klim naar de top", "hoog": 30}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	return IjswandBord.new()

func gast_plek() -> Vector2:
	return Vector2(68, 54)
