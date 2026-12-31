extends BordSpel
## De torenklok 🕒 — Klokzolder (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-torenklok.md`).  SHELL: a stand-in, still to build.

const Beurt := preload("res://games/torenklok/beurt.gd")

func spel_def() -> Dictionary:
	return {"id": "torenklok", "naam": "De torenklok", "kamer": "klokzolder", "obj": "klokzolder_ding",
		"icoon": "🕒", "label": "Torenklok", "taak": "Zet de torenklok gelijk", "hoog": 30}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	return TorenklokBord.new()

func gast_plek() -> Vector2:
	return Vector2(68, 54)
