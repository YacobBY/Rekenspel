extends BordSpel
## Wie stapt uit? 🛗 — Liftkamer (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-uitstap.md`).  SHELL: a stand-in, still to build.

const Beurt := preload("res://games/uitstap/beurt.gd")

func spel_def() -> Dictionary:
	return {"id": "uitstap", "naam": "Wie stapt uit?", "kamer": "liftkamer", "obj": "liftkamer_ding",
		"icoon": "🛗", "label": "Uitstappen", "taak": "Laat de dieren uitstappen", "hoog": 30}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	return UitstapBord.new()

func gast_plek() -> Vector2:
	return Vector2(64, 54)
