extends BordSpel
## Het mozaïek 🟦 — Badhuis (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-mozaiek.md`).  SHELL: a stand-in, still to build.

const Beurt := preload("res://games/mozaiek/beurt.gd")

func spel_def() -> Dictionary:
	return {"id": "mozaiek", "naam": "Het mozaïek", "kamer": "badhuis", "obj": "badhuis_ding",
		"icoon": "🟦", "label": "Mozaïek", "taak": "Leg een mozaïek op de muur", "hoog": 30}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	return MozaiekBord.new()

func gast_plek() -> Vector2:
	return Vector2(60, 52)
