# Godot-spec — Het plakboek (de stickerverzameling)

2026-12-17.  Het eerste verzamelding van het spel: een kind had geen doel voor de lange termijn
(49 minispellen, en niets liet zien welke het al gespeeld had).  Het plakboek geeft elk spel een
sticker, en elke gast ook.  Code: `hotel/plakboek.gd` (`Plakboek`, het tellen, statisch, op de
save), `ui/plakboekblad.gd` (`UiPlakboekBlad` + `Tegel`, het blad), haakjes in `spel/ctx.gd`
(`taak_klaar`), `autoload/hotel.gd` (`wijs_bed`), `autoload/state.gd` (`standaard`, `ontleed`),
`ui/hud.gd` (de ⭐-badge), `scenes/main.gd` (de badge openen, de probe-regel); test
`tests/test_plakboek.gd`.

## 1. Wat er verzameld wordt

- **Eén sticker per spel**: elk spel in `Games.lijst()` dat geen `stub` en niet `vrij` is (dus
  niet `_voorbeeld`, niet `paskamer`) — vandaag 48.  Verdiend wanneer een beurt van dat spel
  **af** is: de ene centrale plek `SpelCtx.taak_klaar` (alle spellen gaan erdoorheen, de
  winkels via `games/_winkel/winkel.gd`), en voor het beddenspel `Hotel.wijs_bed` — het einde
  van elke check-in, met het beddenspel of met de beddensom aan de balie.  Nooit vóór een goed
  antwoord, nooit voor het openen van een spel, nooit na een misser of ⬅ Terug (R2).
- **Drie rangen** naar het aantal afgemaakte beurten: 1 = de sticker, 3 = een zilveren rand,
  6 = een gouden rand (`Plakboek.ZILVER`, `GOUD`).  Meedoen na goede antwoorden; geen rang hangt
  af van meteen goed.
- **Eén sticker per gast**: verdiend op het moment dat die gast klaar is met inchecken (een bed
  heeft, `Hotel.wijs_bed`), niet bij de bel en niet bij het kiezen van de kamer.  Op naam, met
  zijn soort (hond, poes, konijn, gans, vos, varken).  Gasten die nog niet geweest zijn staan
  er niet in (de pool is geen afvinklijst).
- Sterren blijven "voor meedoen", munten "van rekenen": het plakboek verandert geen van beide.

## 2. De save

`s.plakboek = {"spel": {<id>: <beurten>}, "gast": {<naam>: <soort>}, "nieuw": [<sleutel>, ...]}`;
een sleutel is `spel:<id>` of `gast:<naam>`.  `nieuw` = stickers of rangen die erbij kwamen sinds
het boek voor het laatst open was (een sleutel één keer, de laatste achteraan).

- `null` = nog geen sticker (een nieuw hotel schrijft het zo, en houdt het byte voor byte zo).
- Elke save gaat door `State.ontleed()` → `Plakboek.normaliseer(uit, had_veld)`:
  - **zonder het veld** (een hotel van vóór het plakboek): aangevuld uit wat de save weet — elk
    id in `gespeeld` (waar ook `gezien.ster_<id>` in staat) telt als 1 beurt, elke gast in
    `gasten` is een sticker, het beddenspel 1 beurt zodra er een gast is; alles in `nieuw`, zodat
    het boek de eerste keer de weken spelen laat binnenploppen.  Een kind dat al weken speelt
    opent dus geen leeg boek;
  - `null`: blijft zo;
  - anders schoongemaakt: hele getallen ≥ 1, namen → soorten, alleen `nieuw`-sleutels die
    bestaan; een veld van de verkeerde soort wordt aangevuld alsof het nieuw is.  Een kapot
    plakboek kost nooit het hotel.

## 3. Waar het opengaat

- De **⭐-badge** bovenin (`ui/hud.gd`, `ster_badge`) is een knop zoals 💌 (een `Badge`-Button
  van 48 × 48); zijn tekst blijft `⭐ n` (het aantal sterren).  `scenes/main.gd` verbindt hem
  via `_poort` (`chroom:Ster`): een vrije tik voor de rekenwacht, geweigerd tijdens een
  rekenmoment zoals de brievenmuur.
- **Het blad** (`Ui.blad_open`, `UiPlakboekBlad.open()`): titel, dan één regel met de telling
  en rechts daarvan `✖ Sluiten` (bovenaan, zodat een lang boek zijn uitgang nooit onderaan de
  scroll verstopt; een tik naast het blad sluit het ook).  Dan één stuk per kamer met spellen,
  in de volgorde van `Rooms.lijst()`, met het pictogram en de naam van de kamer (die van de
  kamerbalk), elk een meeloopraster van even grote stickers; als laatste `🐾 De gasten`.  Het
  scrollt verticaal; op 1024×768, 412×915 en 915×412 getest.
- **Een sticker** (`Tegel`, getekend, geen emoji-lijst): verdiend = het pictogram van het spel
  (`icoon` van zijn hotspot, anders van zijn taak) groot op een ronde pastelkleurige sticker
  met een witte rand — zilver of goud voor de rangen, getekend met een lichte en een donkere
  kant, goud met een glinster — en de korte naam eronder (de hotspot-`label`; het beddenspel
  heeft er geen en heet `Bedden`).  Nog niet verdiend = hetzelfde pictogram grijs (een
  grijswaarden-shader) op een grijze schijf, de naam gedimd.  Een spel dat het hotel nog niet
  ontgrendelde (`Games.ontgrendeld` false) = een grijze schijf met `?`, zonder naam.  De
  pastelkleur hoort bij het kamerstuk; bij een gast bij zijn soort.
- **Tikken** op een nog niet verdiende, ontgrendelde sticker sluit het blad en brengt het kind
  naar de kamer van dat spel (`Hotel.naar_kamer`); een vrije tik
  (`Reken.laat_door("spel", "plakboek:ga", knop, true)`), dus tijdens een rekenmoment
  geweigerd.  Draait er een spel of staat er een som in beeld, dan is het boek alleen om
  in te kijken: geen sticker is dan een tikdoel (`UiPlakboekBlad.mag_weg`, 2026-12-17 —
  het boek mag niet de enige uitweg uit een som zijn).  Verdiende stickers en
  gasten doen niets (geen tikdoel, maar ze zien er niet uitgeschakeld uit).
- Elke sticker is even groot: zoveel stickers van minstens 84 breed als op de binnenbreedte
  van het blad passen, de rij eerlijk verdeeld (≤ 116: drie vullen de rij van een staande
  telefoon); onder de sticker één regel als elke naam van het boek op die breedte past (de
  tablet), anders twee voor allemaal; een woord nooit gebroken (de letter krimpt tot de vloer van
  12 px als een woord niet past).

## 4. Voelbaar maken (levendig)

- Een sticker of een nieuwe rang: `Snd.sticker()`; de ⭐-badge hoort het via `Hotel.hud()`
  (`UiHud.ververs` vergelijkt `Plakboek.punten`) en het pictogram vliegt er — alleen als
  `World.levendig()` — 0,4 s na de ster van dezelfde beurt naartoe, en de badge popt.  Een
  ander hotel neemt alleen zijn getal over.
- De **eerste** sticker van een spel zegt ook één keer `✨ Nieuwe sticker!` — 0,35 s later en pas
  als de toast die er staat weg is (`Ui.toast` vervangt de toast op het scherm); een toast van
  het spel in hetzelfde frame blijft dus staan.  Vervalt als het scherm of het hotel intussen
  wisselde.
- Opent het boek, dan ploppen de stickers van `nieuw` één voor één binnen met een kleine
  stuiter en een zachte `Snd.plop` (alleen met `World.levendig()`; alles samen ≤ 2,4 s), daarna
  is `nieuw` leeg en bewaard.  Zonder levendig (de testrunner zet het uit) staat alles er
  meteen.
- Alles is versiering: geen hotspot, geen staat buiten het save-veld.

## 5. Bindende teksten (`ui/teksten.gd`)

| constante | tekst |
|---|---|
| `PLAKBOEK_TITEL` | `✨ Het plakboek` |
| `plakboek_telling(a, b)` | `12 van 55 stickers` (verdiend: spellen met een beurt + gasten; totaal: alle spellen + de gasten die er waren) |
| `PLAKBOEK_GASTEN` | `🐾 De gasten` |
| `PLAKBOEK_SLUIT` | `✖ Sluiten` |
| `PLAKBOEK_NIEUW` | `✨ Nieuwe sticker!` (toast) |

📒 zit niet in de emoji-subset (`fonts/Emoji.ttf`) en 📖 is van het meubelboek; ✨ (een sticker
is glanzend en nieuw) wel.  Elke zin ≤ 8 woorden en ≤ 40 tekens, elk teken in de fonts
(`Ui.mist_tekens`), pictogram én woord op elke knop.

## 6. Gereedschap

- `[probe] chroomknop Ster=` bij het opstarten: `tools/speel.js --doe "chroom:Ster"` opent het
  boek; daarna `[probe] plakboek verdiend= totaal= tegels=`, `[probe] bladknop Ksluit=` en per
  sticker die een tik neemt `[probe] bladknop sticker_<id>=` (dus `--doe "chroom:Ster; Ksluit"`
  of `"chroom:Ster; sticker_route"`).
- `tools/speel.js --zet '<json>'` legt eigen velden over de gezaaide save (een plakboek,
  `gespeeld`).
