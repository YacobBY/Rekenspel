class_name UiTekst
extends RefCounted
## Every child-facing string the SHELL owns, verbatim from world.md §7.
##
## They live in one file on purpose (architecture.md §1.1 F3): a reviewer greps
## one place, `tests/test_ui.gd` walks this file's constants for the F4 budget
## and for a glyph the bundled font subset does not carry, and a game never
## copies a shell string into its own directory.
##
## Strings the GAMES own stay in `res://games/<id>/`; strings the day cycle owns
## (prikbord cards, check-in, the bill, the letters) belong to W2 and are not
## repeated here.

# ---------------------------------------------------------- §7.1 shell / HUD
const LOGO := "🛎️ Dierenhotel"
const DAG := "📅 Dag"
const DAG_TITEL := "Dag"
const MUNT_TITEL := "De kassa"
const STER_TITEL := "Sterren"
const GELUID_AAN := "🔊"
const GELUID_UIT := "🔇"
const GELUID_TITEL := "Geluid"
const GELUID_UITLEG := "Geluid aan of uit"
const RONDE_OCHTEND := "☀️ Ochtendronde"
const RONDE_AVOND := "🌙 Avondronde"
const RONDE_VRIJ := "🐾 Vrij spelen"
const PRIKBORD := "📋 Prikbord"
const AVOND := "🌙 Avond"
const VOET := "Dierenhotel Kwispelsteeg · demo · rustig aan, je mag alles zo vaak proberen als je wil"

## The division sign as on a school worksheet (owner 2026-12-14: "het streepje
## tussen de :"): `72 : 8 =` is SHOWN as `72 ÷ 8 =`.  Only on screen — the sums
## in the saves, the beurt files and the frozen `core/sommen.gd` keep " : ", so
## every older sum and fingerprint stays.  A clock time ("10:30") has no spaces
## round the colon and is left alone.
const DEELTEKEN := "÷"
static func schoolteken(tekst: String) -> String:
	return tekst.replace(" : ", " %s " % DEELTEKEN)

# ------------------------------------------------------------- voorlezen
## Voorlezen (2026-12-17, `ui/voorlezen.gd`): a tap on a card's sentence reads
## it aloud.  The card shows this small speaker after its sentence while a
## Dutch voice is known, the sound is on and the parent's switch is on; the
## switch itself is on the start sheet.
const SPREEK_TEKEN := "🔊"
## The start sheet on a phone in a browser tab: without the address bar the room
## and the sums are a sixth bigger (2026-12-22).
const VOL_SCHERM := "⬆ Volledig scherm"
const VOORLEZEN_AAN := "🔊 Voorlezen aan"
const VOORLEZEN_UIT := "🔇 Voorlezen uit"

## A sentence as a person reads it aloud, not as it is written: pictograms
## go, the signs of a sum become words ("×" keer, "÷" and " : " gedeeld door,
## "−" min, "+" plus, "=" is), "€5" is "5 euro", the gap "__" is "hoeveel",
## "kg", "cm", "ml", "g", "m" after a number are words, "½" is "de helft".
## Pure, so `tests/test_voorlezen.gd` reads it on a table of real sentences.
static func spreektekst(zin: String) -> String:
	var t := ""
	for i in zin.length():
		var c := zin.unicode_at(i)
		t += " " if _is_pictogram(c) else char(c)
	t = t.replace(char(0xA0), " ").replace("…", " ")
	# minutes before minus: "50 min" is a time, "70 min 51" (made below) is not
	t = _vervang(t, "(\\d)\\s*min\\b(?!\\s*\\d)", "$1 minuten")
	t = _vervang(t, "€\\s*(\\d+(?:[.,]\\d+)?)", "$1 euro")
	t = t.replace("€", " euro ")
	t = _vervang(t, "_{2,}", " hoeveel ")
	t = _vervang(t, "(?<=\\s)\\?(?=\\s)", "hoeveel")
	t = t.replace("½", " de helft ").replace("¼", " een kwart ").replace("¾", " driekwart ")
	t = _vervang(t, "(?<![A-Za-z])kg(?![A-Za-z])", " kilo ")
	t = _vervang(t, "(?<![A-Za-z])cm(?![A-Za-z])", " centimeter ")
	t = _vervang(t, "(?<![A-Za-z])ml(?![A-Za-z])", " milliliter ")
	t = _vervang(t, "(?<![A-Za-z])km(?![A-Za-z])", " kilometer ")
	t = _vervang(t, "(\\d)\\s*g(?![A-Za-z])", "$1 gram ")
	t = _vervang(t, "(\\d)\\s*m(?![A-Za-z])", "$1 meter ")
	t = _vervang(t, "(\\d)\\s*l(?![A-Za-z])", "$1 liter ")
	t = _vervang(t, "(\\d)\\s*%", "$1 procent ")
	t = t.replace("×", " keer ").replace("÷", " gedeeld door ").replace("−", " min ")
	t = _vervang(t, "(\\d)\\s+x\\s+(\\d)", "$1 keer $2")
	t = _vervang(t, "(\\d)\\s+:\\s+(\\d)", "$1 gedeeld door $2")
	t = _vervang(t, "(\\d)\\s*[-–]\\s*(\\d)", "$1 min $2")
	t = t.replace("+", " plus ").replace("=", " is ").replace("&", " en ")
	t = t.replace("·", ", ").replace(" / ", " ")
	# a word in capitals is read as a word, never spelled
	var hoofd := RegEx.create_from_string("\\b[A-Z]{2,}\\b")
	for m in hoofd.search_all(t):
		t = t.replace(m.get_string(), m.get_string().to_lower())
	t = _vervang(t, "\\s+", " ")
	t = _vervang(t, " ([,.!?;:])", "$1")
	t = _vervang(t, "([,;])(?:\\s*[,;])+", "$1")
	t = _vervang(t, "^[\\s,.;:!?/]+", "")
	t = _vervang(t, "[\\s,;:/]+$", "")
	return t.strip_edges()

static func _vervang(t: String, patroon: String, door: String) -> String:
	return RegEx.create_from_string(patroon).sub(t, door, true)

## An emoji, a pictogram or the glue between them (variation selectors, the
## zero-width joiner, the keycap ring): read aloud as nothing.  The signs of a
## sum (× ÷ − €, ½) are no pictogram.
static func _is_pictogram(c: int) -> bool:
	return (c >= 0x1F000 and c <= 0x1FAFF) or (c >= 0x2600 and c <= 0x27BF) \
		or (c >= 0x2B00 and c <= 0x2BFF) or (c >= 0x2190 and c <= 0x21FF) \
		or (c >= 0x25A0 and c <= 0x25FF) or (c >= 0x2300 and c <= 0x23FF) \
		or (c >= 0xFE00 and c <= 0xFE0F) or c == 0x200D or c == 0x20E3 \
		or c == 0x2139 or c == 0x2705 or (c >= 0xE0020 and c <= 0xE007F)

# ------------------------------------------------------------ §7.2 startscherm
const START_TERUG := "Welkom terug in het Dierenhotel! 👋"
## `Je was bij <n dag|dagen> — met <n gast|gasten>, <n munt|munten> en
## <n ster|sterren>.`  world.md §7.10: `meervoud` is ALWAYS used — "1 sterren"
## makes a six-year-old read the sentence twice (V1 finding 3).
## Since the hotels (2026-10-01) the sheet shows numbers with pictograms on a
## tile per hotel instead; this sentence is what a tile says to a screen reader.
static func start_stand(dagen: int, gasten: int, munten: int, sterren: int) -> String:
	return "Je was bij %s — met %s, %s en %s." % [
		Ui.meervoud(dagen, "dag", "dagen"), Ui.meervoud(gasten, "gast", "gasten"),
		Ui.meervoud(munten, "munt", "munten"), Ui.meervoud(sterren, "ster", "sterren")]

# ------------------------------------------------------------- de hotels
## Save slots (owner 2026-10-01: "En ik wil save files maken"): the tablet
## holds three hotels, each a tile on the start sheet that is told apart
## without reading — its own animal and colour, its number, and the day, the
## stars and the guests as numbers with a pictogram.  `Verder spelen ▸` and
## `Nieuw spel` are gone: a tile IS the button that continues that hotel, an
## empty one starts a new hotel there.
##
## The animal is the HOTEL's, one per slot, and not its first guest's: every
## hotel starts with the same guest (Boef 🐶, the pool has a fixed order), so a
## first-guest picture would make all three tiles look alike.
const HOTEL_ICOON := ["🐶", "🐱", "🐰"]
static func hotel_naam(n: int) -> String:
	return "Hotel %d" % n
## What a hotel is called on its tile: the name its child gave it (2026-12-27,
## `hotel/eigenaar.gd`), or "Hotel n"; and its animal, chosen or of its place.
static func hotel_titel(n: int, naam: String) -> String:
	return naam if not naam.is_empty() else hotel_naam(n)
static func hotel_dier(n: int, dier: String) -> String:
	return dier if not dier.is_empty() else str(HOTEL_ICOON[clampi(n, 1, HOTEL_ICOON.size()) - 1])
## The sheet "whose hotel is this?": pick an animal, give a name.
const PROFIEL := "🐾 Dier en naam"
const PROFIEL_TITEL := "🐾 Wie speelt er?"
const PROFIEL_NAAM := "Naam: %s"
const PROFIEL_GEEN_NAAM := "?"
const PROFIEL_VRAAG := "Hoe heet je?"
const PROFIEL_KLAAR := "✔ Klaar"
## How this child answers a number card (2026-12-28, `hotel/antwoord.gd`): the
## question on the "Wie speelt er?" sheet and its three ways, pictogram over word.
const ANTWOORD_VRAAG := "Hoe geef je antwoord?"
const ANTWOORD_WIJZE := {"schrijf": "✍\nSchrijven", "zeg": "🎤\nZeggen", "knop": "🔢\nKiezen"}
## (the line for the grown-up while 🎤 is chosen is `ZEG_OUDERS`, with the speech texts)
## `📅 3  ⭐ 5  🐾 2` — day, stars, guests.  Each pictogram is glued to its
## number with a no-break space, so a narrow tile wraps between the pairs and
## never between a pictogram and its number.
static func hotel_cijfers(dag: int, sterren: int, gasten: int) -> String:
	return "📅 %d  ⭐ %d  🐾 %d" % [dag, sterren, gasten]
## An empty tile, and the button that asks for a fourth when all three are taken.
const HOTEL_NIEUW := "➕ Nieuw hotel"
## A new hotel when all three are taken: which one goes?  Then once more, with
## that hotel alone on the sheet, before anything is thrown away.
const HOTEL_WEG := "🗑️ Welk hotel mag weg?"
const HOTEL_ZEKER := "🗑️ Weet je het zeker?"
const HOTEL_JA := "✅ Ja, weg ermee"
const HOTEL_NEE := "⬅ Nee, terug"
## For a parent: the hotel as a file (back-up, another tablet), small, under the
## tiles.  `💾 Bewaar` downloads it, `📂 Open` puts a file into a hotel.
const HOTEL_BEWAAR := "💾 Bewaar"
const HOTEL_OPEN := "📂 Open"
const HOTEL_WELKE := "💾 Welk hotel bewaar je?"
## The chrome button that brings the hotels back during play — another child's
## hotel, a new one, or the parent's 💾/📂 on a tablet that had none yet — and
## the title of that sheet (the start sheet's own title says "welcome back").
const HOTELS := "🏨 Hotels"
const HOTELS_TITEL := "🏨 Kies een hotel"
const HOTELS_UITLEG := "Wissel van hotel"
const HOTEL_BEWAARD := "💾 Het hotel is bewaard!"
const HOTEL_GELADEN := "📂 Het hotel is er!"
const HOTEL_KAPOT := "📂 Dit bestand is geen hotel."

# ------------------------------------------------------------ §7.2 de intro
## The welcome of a FRESH game, `ui/intro.gd`: one card that goes by itself
## (owner, 2026-09-24: "geen intro waar je 5x door moet klikken … zonder
## tutorial").  The five tutorial sentences and the `Verder ▸` / `Overslaan ▸▸`
## buttons of the 2026-09-23 story are gone.
const INTRO_WELKOM := "👋 Welkom in het Dierenhotel!"

## The v5 shelter branch of world.md §6.2 cannot happen in this build: the Godot
## export lives on another origin and cannot read the HTML game's localStorage,
## so architecture.md §9 drops every migration.  The three strings are kept here
## so the inventory of world.md §7.2 is complete and correctly worded the day a
## save-import path is added; nothing shows them today.
const START_V5_TITEL := "Er staan nog dieren in de Kwispelsteeg! 🐾"
const START_V5_VERHUIS := "Ja, verhuizen naar het hotel ▸"
const START_V5_BED := "🛏 Geef iedereen een bed"
static func start_v5_regel(gasten: int) -> String:
	return "Je oude opvang staat nog op deze tablet: %s. Neem je ze mee naar het hotel? Ze krijgen dan een echt bed." \
		% Ui.meervoud(gasten, "gast", "gasten")

# ---------------------------------------------------------- §7.3 plattegrond
const KAART_TITEL := "🗺️ De plattegrond"
const KAART_KNOP := "🗺️ Kaart"          ## the tab bar of an upright phone
const KOMT_ERAAN := "%s komt eraan"     ## ... and its panel while a game waits
const KAART_HINT := "Tik op een ruimte om er naartoe te gaan."
const SLUITEN := "✖ Sluiten"          ## pictogram AND word (design contract rule 4)

# ------------------------------------------------------------------ de lift
## The lift between the floors (owner, 2026-09-24: the hotel is a tower;
## stairs from 2026-09-25 to 2026-11-19, then: "Ik wil de trap weghalen en weer
## vervangen voor een selectie menu").  Its button on the opening, the words a
## screen reader says, and the panel it opens — the same tower as the map
## (`ui/plattegrond.gd`): a tap on a room there rides to it, any floor at once.
const LIFT := "Lift"
const LIFT_ICOON := "🛗"
const LIFT_TITEL := "Neem de lift"
const LIFT_BLAD := "🛗 De lift"
const LIFT_HINT := "Waar wil je heen?"

# ------------------------------------------------------------ §7.7 prikbord
## The board is a sheet (owner, 2026-09-23); its cards are the hotel's own
## strings, this is only what the sheet says around them.
const BORD_HINT := "Tik op een taakje om erheen te gaan."

## Where a task card is done, under its sentence: "in de keuken", "in kamer 1",
## "bij het zwembad" — a room with a number has no article, and the pool is a
## place you stand next to, not in.
static func in_kamer(kamer_id: String, naam: String) -> String:
	if kamer_id == "zwembad":
		return "bij het zwembad"
	if naam.to_lower().begins_with("kamer"):
		return "in " + naam.to_lower()
	return "in de " + naam.to_lower()

# ------------------------------------------------------------- §7.4 deuren
## `Ga naar <kamernaam>` — the title of a door hotspot.
static func ga_naar(kamer_naam: String) -> String:
	return "Ga naar %s" % kamer_naam

# --------------------------------------------------------------- §7.9 kassa
const KASSA_TITEL := "💰 De kassa"
const KASSA_UITLEG_1 := "Munten komen uit het uitchecken: elke gast betaalt zijn nachten. Sterren krijg je voor meedoen — of je som klopt of niet."
const KASSA_UITLEG_2 := "In het meubelboek koop je straks nieuwe bedden, mandjes en badkuipen. Meer bedden = meer gasten = grotere sommen."
## The same rule on the till sheet: `💰 1 munt`, `⭐ 1 ster` (V1 finding 3).
static func kassa_munten(n: int) -> String:
	return "💰 %s" % Ui.meervoud(n, "munt", "munten")
static func kassa_sterren(n: int) -> String:
	return "⭐ %s" % Ui.meervoud(n, "ster", "sterren")
static func kassa_snoep(n: int) -> String:
	return "🍬 %d in de snoeppot" % n

# ------------------------------------------------------- §7.8 brievenmuur
const BRIEVEN_TITEL := "💌 De brievenmuur"
const BRIEVEN_UITLEG_1 := "Hier komen de bedankjes van de families die hun dier bij jou lieten slapen."
const BRIEVEN_UITLEG_2 := "Laat een gast zijn nachten uitslapen en reken netjes af — dan komt er post."

# ------------------------------------------------------------------ §7.10
const SPEL_MIS := "💛 Probeer iets anders"

## A miss, said by the animal (S5, owner 2026-09-20).  Pictogram and word in
## one bubble, as always; together they read `🔄 Nog een keer` — three words,
## fourteen characters.  It is not a scolding and it is not a repeat of the
## turn: the same question comes back after a short pause, and nothing was
## taken away to get there.
##
## The plan asked for `😢`.  That codepoint (U+1F622) is not in `fonts/Emoji.ttf`,
## the 112-glyph subset this build ships, so it would have drawn tofu.  🔄
## (U+1F504) is in the subset and is already the house glyph for `opnieuw`
## (voerkar `ICO_OPNIEUW`, tobbe's "opnieuw", bedden's "terug"), so the
## picture says what the word says.  The sadness the plan wanted is not lost:
## it is carried by the animal itself, which goes `sip`.
const MIS_ICOON := "🔄"
const MIS_ZIN := "Nog een keer"

# ---------------------------------------------------------------- het dutje
## Against guessing (owner, 2026-11-19: "als een gebruiker te vaak fout drukt
## gaat het dier slapen", `ui/dutje.gd`).  The warning in the miss bubble once
## the animal is getting tired, and the bubble of the nap itself — with the
## animal's name, or without one where the card has no animal in view; neutral,
## never blaming the child (`docs/SPELLEN-ONDERZOEK-2026-11.md` §3.3).  Each
## sentence has its verb (HOTEL.md §9) and fits 8 words / 40 characters with
## the longest guest name (Stampertje).
const DUTJE_WAARSCHUW_ICOON := "🥱"
const DUTJE_WAARSCHUW := "Rustig denken, niet gokken"
const DUTJE_ICOON := "💤"
const DUTJE_LOS := "Even een dutje doen"

static func dutje_zin(naam: String) -> String:
	return DUTJE_LOS if naam.strip_edges().is_empty() else "%s doet even een dutje" % naam

# ------------------------------------------------------------- de spelbalk
## The one button that leaves a running minigame, always in the same place
## (bottom left of the frame) with the game's name beside it.
const TERUG := "⬅ Terug"
const TERUG_TITEL := "Terug naar het hotel"

## The animal of the turn, beside it (owner, 2026-09-23: "een methode om te
## wisselen met welk dier je de spellen speelt"): `🐶 Boef 🔄`.  Its pictogram
## and its name, and 🔄 for "another one" — tap it and the next animal plays.
##
## The design sketch had ⇄ (U+21C4).  That arrow is in none of the three
## bundled subsets, and not in Noto Sans Symbols 2 either (only Noto Sans Math
## carries it), so it would have drawn tofu; 🔄 is in `fonts/Emoji.ttf` and is
## the house glyph for "nog een keer / opnieuw", which is what a switch is: the
## same game once more, with somebody else.
const SPELER_WISSEL := "🔄"
const SPELER_TITEL := "Speel met een ander dier"

# ------------------------------------------------------------ de rekenwacht
## Owner, 2026-10-09: "Zorg wel dat rekenen altijd een prioriteit wordt en dat
## kinderen niet lang kunnen spelen zonder te rekenen" (`autoload/reken.gd`).
## While the child owes the hotel a sum, one big button says what to do and a
## free tap answers with a see-through bubble — friendly, nothing taken away.
## The design asked for an abacus (U+1F9EE); it is not in `fonts/Emoji.ttf`, so the
## gate wears ➕, which the intro already gives to the sums.
const REKEN_ICOON := "➕"
const REKEN_KNOP := "Rekenen"
const REKEN_TITEL := "Doe eerst een som"
const REKEN_EERST := "Eerst even rekenen!"
## The quick sum: the biscuits the gate lays on the floor, counted.
const REKEN_TEL_ICOON := "🍪"
const REKEN_TEL := "Hoeveel koekjes zie je?"
const REKEN_GOED := "Goed geteld! 🎉"
## ... and its last rung, a room without free floor: a plain sum.
const REKEN_SAMEN := "Hoeveel is het samen?"

## The label of the animal button.  The pictogram is the hotel's own
## (`Hotel.DIER_ICOON`, the one its "komt eraan" bubbles wear).  In the rail
## beside the frame the name goes on a line of its own under the two pictures,
## so the button stays as narrow as the rail (three chips of 48 units).
static func speler_knop(icoon: String, naam: String, rail := false) -> String:
	if rail:
		return "%s %s\n%s" % [icoon, SPELER_WISSEL, naam]
	return "%s %s %s" % [icoon, naam, SPELER_WISSEL]

# ------------------------------------------------------------ het plakboek
## The sticker album behind the ⭐ badge (2026-12-17, `hotel/plakboek.gd`,
## `.fanout/specs/godot/plakboek.md`).  📒 is not in the emoji subset and 📖 is
## the meubelboek's, so the album wears ✨ (a sticker is shiny and new).
const PLAKBOEK_TITEL := "✨ Het plakboek"
const PLAKBOEK_NIEUW := "✨ Nieuwe sticker!"
const PLAKBOEK_GASTEN := "🐾 De gasten"
const PLAKBOEK_SLUIT := "✖ Sluiten"
## Under the title: the stickers earned of those there are (games + guests met).
static func plakboek_telling(verdiend: int, totaal: int) -> String:
	return "%d van %d stickers" % [verdiend, totaal]

# ------------------------------------------------------------- het avontuur
## Het avontuur (2026-12-28, `hotel/avontuur.gd`): the hotel opens room by room
## for stars EARNED.  Everything a child reads about it says how many stars are
## still to earn ("nog 3 ⭐"), never a total — the ⭐ badge can go down (stickers
## are bought with stars), the way to the next room cannot.  Every sentence is
## ≤ 8 words and ≤ 40 characters with the longest room ("de muziekkamer") and the
## rocket's 140 stars (`tests/test_avontuur.gd`).
const AVONTUUR_SLOT_ICOON := "🔒"
const AVONTUUR_OPEN_ICOON := "🔓"
const AVONTUUR_BEKERS := ["", "🥉 Bronzen beker voor %s!", "🥈 Zilveren beker voor %s!",
	"🥇 Gouden beker voor %s!"]
## The parents' switch on "📊 Voor ouders" (on / off) and the line above it.
const AVONTUUR_ALLES_OPEN := "🔓 Alle kamers openen"
const AVONTUUR_WEER_SLOT := "🔒 Kamers weer verdienen"
const AVONTUUR_OUDERS_VRIJ := "Avontuur: alle kamers staan open (door een ouder)."
## "het zwembad" -> "Het zwembad"
static func avontuur_hoofd(kamer: String) -> String:
	return kamer.substr(0, 1).to_upper() + kamer.substr(1)
## What a tapped lock says: "🔒 Nog 3 ⭐ voor het zwembad".
static func avontuur_slot(nog: int, kamer: String) -> String:
	if nog <= 0:
		return "%s %s gaat zo open!" % [AVONTUUR_OPEN_ICOON, avontuur_hoofd(kamer)]
	return "%s Nog %d ⭐ voor %s" % [AVONTUUR_SLOT_ICOON, nog, kamer]
## The small pill on a shut door and on a shut room of the map: "3 ⭐".
static func avontuur_nog(nog: int) -> String:
	return "%d ⭐" % maxi(0, nog)
## The pill on the ⭐ badge: the next room's pictogram and the stars to go.
static func avontuur_doel(icoon: String, nog: int) -> String:
	return "%s %d" % [icoon, maxi(0, nog)]
## "🔓 Het zwembad is open!" and its present "🎁 5 munten".
static func avontuur_open(kamer: String) -> String:
	return "%s %s is open!" % [AVONTUUR_OPEN_ICOON, avontuur_hoofd(kamer)]
## Several rooms at once — a hotel that already had the stars when the rooms were
## built, or a long evening of play — say so together: "🔓 6 nieuwe kamers zijn open!"
static func avontuur_open_veel(aantal: int) -> String:
	return "%s %d nieuwe kamers zijn open!" % [AVONTUUR_OPEN_ICOON, aantal]
static func avontuur_kado(munten: int) -> String:
	return "🎁 1 munt" if munten == 1 else "🎁 %d munten" % munten
## "🏅 Een medaille voor elk dier!" — and for a plural that is one present
## (`meer`, 2026-12-28): "🦋 Vleugeltjes voor elk dier!"
static func avontuur_stuk(icoon: String, naam: String, meer := false) -> String:
	if meer:
		return "%s %s voor elk dier!" % [icoon, naam.substr(0, 1).to_upper() + naam.substr(1)]
	return "%s Een %s voor elk dier!" % [icoon, naam]
## ... and the pieces of several rooms together, as pictures: "🎁 ⛑️🤿🧳 voor elk dier!"
static func avontuur_stukken(iconen: Array) -> String:
	return "🎁 %s voor elk dier!" % "".join(iconen.slice(0, 10))
## "🧳 Je bent nu Piccolo!"
static func avontuur_rang(icoon: String, naam: String) -> String:
	return "%s Je bent nu %s!" % [icoon, naam]
## "🥉 Bronzen beker voor de keuken!"
static func avontuur_beker(graad: int, kamer: String) -> String:
	return str(AVONTUUR_BEKERS[clampi(graad, 1, 3)]) % kamer
## The parents' line: "Avontuur: 🧳 Piccolo · 12 ⭐ verdiend · 3 van 19 kamers open".
static func avontuur_ouders(rang: String, ster: int, open: int, totaal: int) -> String:
	return "Avontuur: %s · %d ⭐ verdiend · %d van %d kamers open" % [rang, ster, open, totaal]
## The rank under a hotel's name on the start sheet: "🧳 Piccolo · 12 ⭐".
## (no-break spaces: the pictogram stays with its word and the number with its star)
static func avontuur_tegel(rang: String, ster: int) -> String:
	return "%s · %d\u00a0⭐" % [rang.replace(" ", "\u00a0"), ster]

## On the map: a room that is open and that the child has not been in.
const NIEUW_ICOON := "✨"

# ------------------------------------------------------------- voor ouders
## The grown-up's sheet behind the start sheet (2026-12-17, `ui/oudersblad.gd`,
## `hotel/oefenlog.gd`): what the child practised and how it went.  For an
## adult, so a line may be longer than a card's 8 words, but every line stays
## short and plain.  Every glyph is in the bundled fonts (`Ui.mist_tekens`).
const OUDERS := "📊 Voor ouders"
const OUDERS_TITEL := "📊 Voor ouders"
## The strands (`hotel/leerlijnen.gd`) in school order: id, pictogram, name.
## ➗ 🔢 🧭 🧩 are not in the emoji subset, hence 🍪 📌 🧱 ✨.
const OUDERS_LIJNEN := [
	["plus-min", "➕", "Optellen en aftrekken"],
	["tafels", "✖", "Tafels"],
	["delen", "🍪", "Delen"],
	["getallenlijn", "📌", "Getallen en getallenlijn"],
	["gelijkheid", "⚖", "Het =-teken"],
	["schatten", "🫙", "Schatten"],
	["geld", "💶", "Geld"],
	["klok", "🕒", "Klok en kalender"],
	["meten", "📏", "Meten en wegen"],
	["ruimte", "🧱", "Ruimte en vormen"],
	["breuken", "🍰", "Breuken"],
	["verhoudingen", "🥚", "Verhoudingen"],
	["patronen", "🔁", "Patronen en regels"],
	["tabellen", "📋", "Turven en tabellen"],
	["overig", "✨", "Overig"],
]
const OUDERS_OORDEEL := {
	"weinig": "nog te weinig gespeeld",
	"goed": "gaat goed",
	"oefent": "oefent nog",
	"lastig": "lastig — samen bekijken?",
}
const OUDERS_NIET := "nog niet gespeeld"
const OUDERS_ONGEMETEN := "nog niet gemeten"
const OUDERS_NOG_NIET := "Nog niet gespeeld: %s"
const OUDERS_NOG_NIET_GEMETEN := "Gespeeld, nog niet gemeten: %s"
const OUDERS_SPELLEN := "Spellen: %s"
const OUDERS_UITLEG := "Goed = in één keer het juiste antwoord. Dit overzicht verandert niets aan het spel en blijft op dit apparaat."
static func ouders_hotel(n: int, dag: int, gasten: int) -> String:
	return "%s %s · dag %d · %s" % [HOTEL_ICOON[clampi(n, 1, HOTEL_ICOON.size()) - 1],
		hotel_naam(n), dag, "1 gast" if gasten == 1 else "%d gasten" % gasten]
static func ouders_wissel(n: int) -> String:
	return "%s %s" % [HOTEL_ICOON[clampi(n, 1, HOTEL_ICOON.size()) - 1], hotel_naam(n)]
## `State.band()`: 4 is the end of groep 4, 5 is groep 5 (AGENTS.md §1 rule 1).
static func ouders_niveau(band: int) -> String:
	if band >= 5:
		return "Speelt nu op: groep 5"
	if band == 4:
		return "Speelt nu op: eind groep 4"
	return "Speelt nu op: groep %d" % band
## How much was measured: the turns, over the hotel days since the logbook began.
static func ouders_gedaan(beurten: int, dagen: int, sinds: int) -> String:
	if beurten <= 0:
		return "Nog geen sommen-beurten gemeten."
	var b := "1 sommen-beurt" if beurten == 1 else "%d sommen-beurten" % beurten
	var d := "1 speeldag" if dagen == 1 else "%d speeldagen" % dagen
	if sinds > 1:
		return "%s in %s (sinds dag %d)" % [b, d, sinds]
	return "%s in %s" % [b, d]
static func ouders_keer(n: int) -> String:
	return "%d keer" % n
static func ouders_procent(p: int) -> String:
	return "%d %%" % p

# ------------------------------------------------- zeggen (2026-12-28, het zegvlak)
## The answer SAID instead of written (`ui/zegvlak.gd`, `ui/spraak.gd`).  The
## child's lines: a pictogram, a space, the words — at most 8 words and 40
## characters (HOTEL.md §9); the zegvlak draws the pictogram on the microphone
## and the words under it.
const ZEG_KNOP := "🎤 Zeg het"
const ZEG_LUISTER := "👂 Ik luister"
const ZEG_NOG_EENS := "🗣 Zeg het nog eens"
const ZEG_HOORDE := "👂"
## The ear's model is still coming in (the first time 40 MB): a tap waits for it.
const ZEG_LAADT := "⬇ Even wachten"
## The browser asks whether the microphone may be used.
const ZEG_MAG := "🎤 Mag ik luisteren?"
## The ear gives up for this card: the writing board takes its place.
const ZEG_SCHRIJF := "✍ Schrijf het maar"
## Where a grown-up chooses how the child answers.
const ZEG_KEUZE := "🎤 Zeggen"
## The line for the grown-up on that sheet while 🎤 is chosen: the ear runs on
## the device (`web/oor/`, `ui/spraak.gd`), nothing of the voice goes anywhere.
const ZEG_OUDERS := "De stem blijft op dit toestel. De eerste keer haalt het spel 40 MB op."
