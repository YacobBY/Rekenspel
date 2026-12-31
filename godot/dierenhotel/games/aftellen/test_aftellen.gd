extends BordProef
## Aftellen maar! (`games/aftellen`): the exam of every tall game (`tests/bordproef.gd`) and
## what only this game has to prove.

func spel() -> String:
	return "aftellen"

func beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return AftellenBeurt.maak(n, band, dag, nr)

func test_de_beurten() -> void:
	keur_beurten()

func test_het_antwoord_heeft_geen_vaste_plek() -> void:
	keur_plek_antwoord()

func test_een_hele_beurt() -> void:
	await keur_beurt()

func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	await keur_terug()

func test_op_elk_scherm() -> void:
	await keur_schermen()

func test_zonder_gasten() -> void:
	await keur_zonder_gasten()
