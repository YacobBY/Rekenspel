class_name HotelLeerlijnen
extends RefCounted
## The learning line of every game, in ONE place (the prikbord's day menu,
## golf 3, 2026-12-13; design `tmp/golf3/review/geheel.md` §2: "Elk spel krijgt
## één etiket leerlijn").  The board never shows two cards of the same line at
## once, and it prefers a line the child did not play yesterday
## (`HotelPrikbord.rangschik`).
##
## Deliberately NOT a key in each game's `definitie()`: one table is easier to
## keep honest (and to read next to the curriculum table of the review) than
## forty-five files.  A game that is not in the table — a new one, a test's
## stand-in — gets `STANDAARD`; give it a real line here when it is added.
##
## One label per game: the strand the child practises MOST in that game at
## band 4 (the floor), even when band 5 adds a second one (ranja: capacity, then
## litres; post: the number line, then a product on the letter).

const STANDAARD := "overig"

const LIJN := {
	# a × b in a story: rows of biscuits, bars of ticks, pins, boots, discs
	"band": "tafels", "koekjes": "tafels", "sterren": "tafels",
	"kegels": "tafels", "sjoel": "tafels", "pootjes": "tafels",
	"voerkar": "tafels",
	# ... and the bare tables, written on the chalkboard from memory
	"schooltje": "tafels",
	# sharing and measuring out, with and without a rest
	"tobbe": "delen", "groepsfoto": "delen", "trommel": "delen",
	"pakje": "delen",
	# whole euros: buying, paying exactly, checking a bill
	"meubels": "geld", "kraam": "geld", "hoeden": "geld", "sjaals": "geld",
	"schoenen": "geld", "luxe": "geld", "foto": "geld", "nota": "geld",
	# the clock, a duration and the calendar
	"wekker": "klok", "film": "klok", "boeking": "klok",
	# kilos, capacity with a measure, perimeter and area, length in cm and m,
	# a dial in kg and grams
	"weeg": "meten", "ranja": "meten", "hekjes": "meten", "groei": "meten",
	"weegpost": "meten",
	# + and − across the ten
	"bedden": "plus-min", "snoeper": "plus-min", "eendjes": "plus-min",
	# where a number lives between its neighbours and tens
	"sleutels": "getallenlijn", "hinkel": "getallenlijn",
	"zwembad": "getallenlijn", "post": "getallenlijn", "oogst": "getallenlijn",
	# place value: tubes of ten and boxes of a hundred, jumps of 10 and 100
	"knikkers": "getallenlijn",
	# positions between the marks of a standing number line, to 100 and 1000
	"ballon": "getallenlijn",
	# "=" as "weighs the same"
	"wip": "gelijkheid",
	# a part of a whole, a recipe scaled up
	"taart": "breuken", "recept": "verhoudingen",
	# a rule that goes on: party tables, the function machine, the gates
	"feesttafel": "patronen", "machine": "patronen", "poortjes": "patronen",
	# directions, building, mirror images
	"route": "ruimte", "bouwplan": "ruimte", "spiegel": "ruimte",
	# a measure to estimate with; tallying in a chart
	"snoeppot": "schatten", "was": "tabellen",
	# the ten of 2026-12-31: ordering numbers, a number row that goes on, filling
	# up to an exact height, a number wall, the clock in digits, a picture graph
	# with a legend, a table backwards (a rectangle of T tiles), multiples, parts
	# of a whole on a standing bar, < and >
	"uitstap": "getallenlijn", "glijden": "getallenlijn", "aftellen": "patronen",
	"koffertoren": "plus-min", "tonnen": "plus-min", "torenklok": "klok",
	"kopvanjut": "tabellen", "mozaiek": "tafels", "ijswand": "tafels",
	"peilglas": "breuken",
}

## The line of game `spel_id`; `STANDAARD` for a game the table does not know.
static func van(spel_id: String) -> String:
	return str(LIJN.get(spel_id, STANDAARD))

## Every line the table uses, sorted (tests and the review read this).
static func alle() -> Array[String]:
	var uit: Array[String] = []
	for v in LIJN.values():
		if not uit.has(str(v)):
			uit.append(str(v))
	uit.sort()
	return uit
