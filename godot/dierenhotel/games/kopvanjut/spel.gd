extends BordSpel
## Kop van Jut 🔔 — Kermis (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-kopvanjut.md`).  SHELL: a stand-in, still to build.

const Beurt := preload("res://games/kopvanjut/beurt.gd")

func spel_def() -> Dictionary:
	return {"id": "kopvanjut", "naam": "Kop van Jut", "kamer": "kermis", "obj": "kermis_ding",
		"icoon": "🔔", "label": "Kop van Jut", "taak": "Sla de bel op de kermis", "hoog": 30}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	return KopvanjutBord.new()

func gast_plek() -> Vector2:
	return Vector2(64, 56)
