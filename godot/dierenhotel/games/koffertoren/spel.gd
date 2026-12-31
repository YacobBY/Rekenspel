extends BordSpel
## De koffertoren 🧳 — Kelder (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-koffertoren.md`).  SHELL: a stand-in, still to build.

const Beurt := preload("res://games/koffertoren/beurt.gd")

func spel_def() -> Dictionary:
	return {"id": "koffertoren", "naam": "De koffertoren", "kamer": "kelder", "obj": "kelder_ding",
		"icoon": "🧳", "label": "Koffertoren", "taak": "Stapel de koffers in de lift", "hoog": 30}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	return KoffertorenBord.new()

func gast_plek() -> Vector2:
	return Vector2(60, 52)
