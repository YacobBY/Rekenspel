class_name ArtGasten
extends RefCounted
## The four guests, their fifteen poses, the three accessories and the feeding
## bowl — a one-to-one port of `demos/dierenhotel/art.js` (art-sound-rules.md
## §4, §5, §6, §7).  Pure: same arguments, same voxel list, always.
##
## Grid: x = length (0 = tail, ~29 = nose), y = height (0 = ground), z = depth
## 0..15 with the heart at 7.5.  The feeding bowl sits at x 26..33.

const INK := Color("#4A3B33")
const WIT := Color("#FFF7EC")
const OOG := Color("#5B4840")   ## soft dark brown, never black
const NEUS := Color("#7E6255")  ## nose / mouth line, one step softer still
const BAND := Color("#6BC5A4")  ## the dog's collar

## the HTML's four first, then the two of 2026-10-07, then the four of 2026-12-28
const SOORTEN := ["hond", "poes", "konijn", "gans", "vos", "varken",
	"beer", "kikker", "pinguin", "olifant"]

const PAL := {
	"hond": {"b": Color("#EEC194"), "d": Color("#D3996A"), "e": Color("#B4744A"), "l": Color("#FCE8D3")},
	"poes": {"b": Color("#C9CCDC"), "d": Color("#A0A6C0"), "e": Color("#F4C8D5"), "l": Color("#EDEFF6")},
	"konijn": {"b": Color("#F5E7EC"), "d": Color("#DCC6D3"), "e": Color("#F5B0C2"), "l": Color("#FFFBF6")},
	"gans": {"b": Color("#FDF8EA"), "d": Color("#E0D8C2"), "e": Color("#F6A957"), "l": Color("#FFFCF4")},
	# the two of 2026-10-07 (owner: "maak nog twee extra dieren"): no HTML original,
	# no golden plate in tests/gouden; the pixel goldens are the game's own
	"vos": {"b": Color("#EC8752"), "d": Color("#CF6D3E"), "e": Color("#7E4D3C"), "l": Color("#FFF4E8")},
	"varken": {"b": Color("#F6B8C4"), "d": Color("#E08EA0"), "e": Color("#D97A92"), "l": Color("#FBD9DF")},
	# the four of 2026-12-28 (owner: "Kan je ook nog extra dieren en kleren
	# bijmaken?"): four silhouettes and colours none of the six has — a chocolate
	# bear, a leaf-green frog, a slate-blue penguin that stands upright, and a
	# sky-blue elephant (the cat is lilac grey; this one is clearly blue)
	"beer": {"b": Color("#B5825A"), "d": Color("#966644"), "e": Color("#E9BC94"), "l": Color("#F5E2C6")},
	"kikker": {"b": Color("#8FCF6F"), "d": Color("#6DB257"), "e": Color("#F29AAE"), "l": Color("#F1F7C9")},
	"pinguin": {"b": Color("#5E6F96"), "d": Color("#4A5A7E"), "e": Color("#F6A957"), "l": Color("#FFFDF6")},
	"olifant": {"b": Color("#9FBBE3"), "d": Color("#7F9FCE"), "e": Color("#F4B4C6"), "l": Color("#D3E2F6")},
}
const KOM := {
	"schaal": Color("#DFC6D6"), "rand": Color("#F8E7F1"),
	"brok": Color("#BC8149"), "brok2": Color("#97663A"),
}

## Accessories, in the fixed order that makes a list into one cache key.  The
## HTML's three come first and keep their places, so every key and every golden
## plate they had stays exactly what it was; the wardrobe of the shops follows
## (owner, 2026-09-24, see `KLEDING`).
const ACC_NAMEN := ["hoedje", "sjaaltje", "bal",
	"pet", "strohoed", "strik", "kroon",
	"streepsjaal", "das", "parels",
	"gympjes", "laarsjes", "sokjes", "slofjes",
	"zonnebril",
	# the extra goods of 2026-10-07 (owner: "nog extra accessoires om te kopen
	# bij de kraampjes"), after everything that was there, so no key changes
	"feestmuts", "bloem", "bandana", "belletjes",
	"zwemvliezen", "pantoffels", "regenlaarsjes",
	"tiara", "sterrenbril", "pompoen", "goudbal",
	# the adventure's own pieces (2026-12-28, `hotel/avontuur.gd`): no stall
	# sells them, a room that opens gives them — last, so no key changes
	"medaille", "sterrenkroon",
	# 2026-12-28 (owner: "Kan je ook nog extra dieren en kleren bijmaken?"): real
	# clothes for the BODY (slot `lijf`), things on the BACK (slot `rug`) and more
	# for head, paws and play — last again, so no key and no golden plate moves
	"cowboyhoed", "muts", "bloemenkrans",
	"trui", "jurkje", "regenjas", "zwemband", "tuinbroek", "schort", "pyjama",
	"rugzak", "cape", "vleugeltjes",
	"rolschaatsen", "knuffel",
	# the ten presents of 2026-12-31, one for each of the ten new rooms, in the
	# order in which those open — last once more
	"bouwhelm", "duikfles", "koffertje", "handdoek", "suikerspin",
	"clownskraag", "duikbril", "zakhorloge", "skis", "ruimtepak"]
const HOED := BAND
const HOED_LINT := WIT
const SJAAL := Color("#F6A957")      ## PAL.gans.e
const SJAAL_FR := WIT
const BAL_KL := Color("#F4C8D5")     ## PAL.poes.e
const BAL_BAND := WIT
## The pink ball vanishes against the pink pig (I1c): on Knor it is blue.
const BAL_KL_VARKEN := Color("#6FA8DC")     ## = PET_KL

## THE WARDROBE (owner, 2026-09-24: "meer aanpassingsmogelijkheden in de
## minigames, zoals kleding of andere outfit-opties" — "Maak ze niet te groot
## op het dier wanneer ze gedragen worden, het dier moet wel een beetje
## herkenbaar blijven").  Every piece has a SLOT, and an animal wears at most
## one piece per slot (`World.accessoire` takes the old one off).  Every piece
## stays small on purpose:
##   hoofd  at most three layers over the head, and never lower than the top
##          of the eyes (`_kop_vrij`), so the face always stays in view;
##   nek    at most one voxel off the skin (since 2026-12-31 two exceptions
##          that are the joke: a clown's ruff and a watch as big as a plate);
##   poten  only repaints the paws (the bottom layers), nothing is added —
##          but for the skis, a plank under them;
##   ogen   one voxel in front of the face, the eyes' own size (the diving
##          mask is wider and has a snorkel, the eyes are drawn on its glass);
##   speel  the ball of the HTML, held against the chest;
##   lijf   (2026-12-28) clothes: the TRUNK repainted between haunch and neck —
##          never the head, the tail or the paws below the knee — plus at most
##          a frill two voxels off the skin (a skirt, a swim ring);
##   rug    (2026-12-28) one thing on the back, never higher than the head.
## `naam` and `lid` are what a card says ("de pet", "de gympjes"); `veel` marks
## a pair of things — shoes are sold per shoe, one per paw (`poten_van`).
## Only the shoe stall counts paws: elsewhere a pair (the souvenir stall's
## flippers and slippers, the luxury slippers) is one thing at one price.
const KLEDING := {
	"hoedje": {"slot": "hoofd", "icoon": "🎩", "naam": "hoedje", "lid": "het"},
	"sjaaltje": {"slot": "nek", "icoon": "🧣", "naam": "sjaaltje", "lid": "het"},
	"bal": {"slot": "speel", "icoon": "⚽", "naam": "bal", "lid": "de"},
	"pet": {"slot": "hoofd", "icoon": "🧢", "naam": "pet", "lid": "de"},
	"strohoed": {"slot": "hoofd", "icoon": "👒", "naam": "strohoed", "lid": "de"},
	"strik": {"slot": "hoofd", "icoon": "🎀", "naam": "strik", "lid": "de"},
	"kroon": {"slot": "hoofd", "icoon": "👑", "naam": "kroon", "lid": "de"},
	"streepsjaal": {"slot": "nek", "icoon": "🧣", "naam": "streepsjaal", "lid": "de"},
	"das": {"slot": "nek", "icoon": "👔", "naam": "das", "lid": "de"},
	"parels": {"slot": "nek", "icoon": "📿", "naam": "parelketting", "lid": "de"},
	"gympjes": {"slot": "poten", "icoon": "👟", "naam": "gympjes", "lid": "de", "veel": true},
	"laarsjes": {"slot": "poten", "icoon": "👢", "naam": "laarsjes", "lid": "de", "veel": true},
	"sokjes": {"slot": "poten", "icoon": "🧦", "naam": "sokjes", "lid": "de", "veel": true},
	"slofjes": {"slot": "poten", "icoon": "🥿", "naam": "gouden slofjes", "lid": "de", "veel": true},
	"zonnebril": {"slot": "ogen", "icoon": "🕶️", "naam": "zonnebril", "lid": "de"},
	# 2026-10-07: more to buy at the stalls.  Every icon is in fonts/tekens.txt;
	# every name keeps "<gast> draagt nu de <naam>!" under 40 characters.
	"feestmuts": {"slot": "hoofd", "icoon": "🥳", "naam": "feestmuts", "lid": "de"},
	"bloem": {"slot": "hoofd", "icoon": "🌸", "naam": "bloem", "lid": "de"},
	"bandana": {"slot": "nek", "icoon": "💙", "naam": "bandana", "lid": "de"},
	"belletjes": {"slot": "nek", "icoon": "🔔", "naam": "belletjes", "lid": "de"},
	"zwemvliezen": {"slot": "poten", "icoon": "🦆", "naam": "zwemvliezen", "lid": "de", "veel": true},
	"pantoffels": {"slot": "poten", "icoon": "🩰", "naam": "pantoffels", "lid": "de", "veel": true},
	"regenlaarsjes": {"slot": "poten", "icoon": "💙", "naam": "regenlaarsjes", "lid": "de", "veel": true},
	"tiara": {"slot": "hoofd", "icoon": "✨", "naam": "tiara", "lid": "de"},
	"sterrenbril": {"slot": "ogen", "icoon": "👓", "naam": "sterrenbril", "lid": "de"},
	"pompoen": {"slot": "speel", "icoon": "🎃", "naam": "pompoen", "lid": "de"},
	"goudbal": {"slot": "speel", "icoon": "🎾", "naam": "goudbal", "lid": "de"},
	# 2026-12-28, the adventure (`Avontuur.STAPPEN`): earned, never sold — a
	# medal when the post room opens, a crown of stars on the roof
	"medaille": {"slot": "nek", "icoon": "🏅", "naam": "medaille", "lid": "de"},
	"sterrenkroon": {"slot": "hoofd", "icoon": "👑", "naam": "sterrenkroon", "lid": "de"},
	# 2026-12-28: three hats, three things to wear from the stalls, a pair of
	# roller skates and a cuddly toy; and the adventure's presents — a swim ring
	# (zwembad), dungarees (kas), an apron (bakkerij), pyjamas (wasserij), a
	# backpack (winkels), a cape (speelzaal) and wings (muziekkamer).  `meer`
	# marks a plural that is ONE thing to give ("vleugeltjes voor elk dier").
	"cowboyhoed": {"slot": "hoofd", "icoon": "🤠", "naam": "cowboyhoed", "lid": "de"},
	"muts": {"slot": "hoofd", "icoon": "⛄", "naam": "muts", "lid": "de"},
	"bloemenkrans": {"slot": "hoofd", "icoon": "🌼", "naam": "bloemenkrans", "lid": "de"},
	"trui": {"slot": "lijf", "icoon": "👚", "naam": "trui", "lid": "de"},
	"jurkje": {"slot": "lijf", "icoon": "👗", "naam": "jurkje", "lid": "het"},
	"regenjas": {"slot": "lijf", "icoon": "🧥", "naam": "regenjas", "lid": "de"},
	"zwemband": {"slot": "lijf", "icoon": "🛟", "naam": "zwemband", "lid": "de"},
	"tuinbroek": {"slot": "lijf", "icoon": "👖", "naam": "tuinbroek", "lid": "de"},
	"schort": {"slot": "lijf", "icoon": "🧁", "naam": "schort", "lid": "het"},
	"pyjama": {"slot": "lijf", "icoon": "🌙", "naam": "pyjama", "lid": "de"},
	"rugzak": {"slot": "rug", "icoon": "🎒", "naam": "rugzak", "lid": "de"},
	"cape": {"slot": "rug", "icoon": "🦸", "naam": "cape", "lid": "de"},
	"vleugeltjes": {"slot": "rug", "icoon": "🦋", "naam": "vleugeltjes", "lid": "de", "meer": true},
	"rolschaatsen": {"slot": "poten", "icoon": "🛼", "naam": "rolschaatsen", "lid": "de", "veel": true},
	"knuffel": {"slot": "speel", "icoon": "🧸", "naam": "knuffel", "lid": "de"},
	# 2026-12-31, the ten new rooms (`Avontuur.STAPPEN`): earned, never sold.
	# These are JOKES a child sees across the room on a phone, so each is one
	# big shape in one clear colour: a hard hat (liftkamer), an air tank
	# (aquarium), a suitcase (kelder), a towel round the head (badhuis), candy
	# floss (kermis), a clown's ruff (circus), a diving mask with a snorkel
	# (glijbaan), a watch as big as a plate (klokzolder), skis (berghut) and a
	# space suit (raketbasis)
	"bouwhelm": {"slot": "hoofd", "icoon": "⛑️", "naam": "bouwhelm", "lid": "de"},
	"duikfles": {"slot": "rug", "icoon": "🤿", "naam": "duikfles", "lid": "de"},
	"koffertje": {"slot": "speel", "icoon": "🧳", "naam": "koffertje", "lid": "het"},
	"handdoek": {"slot": "hoofd", "icoon": "🛁", "naam": "handdoek", "lid": "de"},
	"suikerspin": {"slot": "speel", "icoon": "🍭", "naam": "suikerspin", "lid": "de"},
	"clownskraag": {"slot": "nek", "icoon": "🤡", "naam": "clownskraag", "lid": "de"},
	"duikbril": {"slot": "ogen", "icoon": "🥽", "naam": "duikbril", "lid": "de"},
	"zakhorloge": {"slot": "nek", "icoon": "⌚", "naam": "zakhorloge", "lid": "het"},
	"skis": {"slot": "poten", "icoon": "🎿", "naam": "ski’s", "lid": "de", "veel": true, "meer": true},
	"ruimtepak": {"slot": "lijf", "icoon": "🚀", "naam": "ruimtepak", "lid": "het"},
}
## `lijf` and `rug` (2026-12-28) stand where a child looks from top to toe; no
## save holds a slot, only piece names.
const SLOTEN := ["hoofd", "nek", "lijf", "rug", "poten", "ogen", "speel"]

const PET_KL := Color("#6FA8DC")
const PET_KLEP := Color("#5A92C8")
const STRO := Color("#EFD08A")
const STRO_LINT := Color("#E97B8E")
const STRIK_KL := Color("#F28BB0")
const STRIK_KNOOP := Color("#D9709A")
const GOUD := Color("#F2C94C")
const GOUD_D := Color("#D9A93A")
const ROBIJN := Color("#E4574B")
const STREEP_KL := Color("#7FB3E0")
const DAS_KL := Color("#D96A6A")
const DAS_KNOOP := Color("#B85454")
const PAREL := Color("#FBF4E8")
const PAREL_D := Color("#E6D8C6")
const GYMP := Color("#E86A5E")
const LAARS := Color("#F2C94C")
const LAARS_RAND := Color("#E0B23A")
const SOK := Color("#F4A6C0")
const MONTUUR := Color("#4A3B45")
const GLAS := Color("#5E5470")
## the goods of 2026-10-07
const FEEST := Color("#F28BB0")
const BANDANA := Color("#5B8FD6")
const ZWEMVLIES := Color("#3FB59B")    ## sea green: orange vanished on the goose's own feet
const PANTOFFEL := Color("#B98BC4")
const PANTOFFEL_L := Color("#D9B8E0")
const REGEN := Color("#4F86C6")
const REGEN_RAND := Color("#8FBCE8")
const ZILVER_D := Color("#C4CBD6")
const SAFFIER := Color("#4F7BE0")
const STER_GLAS := Color("#BFE3F2")
const POMPOEN := Color("#F08A3C")
const POMPOEN_STEEL := Color("#4E8A4A")
## the tiara: silver a shade darker than white fur on a gold band, so it shows
## on the rabbit and the goose too (a near-white silver vanished against them)
const TIARA_KL := Color("#AEB8CC")
const TIARA_BAND := GOUD_D
## the adventure's pieces (2026-12-28): a red and white ribbon with a gold
## medal, and a crown of pale star gold on a night blue band with a white stone
const LINT := Color("#D94B4B")
const STERKROON := Color("#FFE27A")
const NACHTBAND := Color("#3B4A8C")

## the clothes of 2026-12-28
const TRUI := Color("#D95B55")
const TRUI_RAND := Color("#FFF1DC")
const REGENJAS := Color("#F7D046")
const REGENJAS_D := Color("#DFA92A")
const JURK := Color("#F28DB8")
const JURK_ROK := Color("#F9C6DC")
const DENIM := Color("#5E86C1")
const DENIM_D := Color("#46699F")
const SCHORT_B := Color("#E8746E")
const SCHORT_BAND := Color("#C9524F")
const PYJ := Color("#9CC4EC")
const BAND_ROOD := Color("#E8574F")
const RUGZAK := Color("#E8734A")
const RUGZAK_L := Color("#F4A27C")
const RUGZAK_D := Color("#B5533A")
const RUGZAK_ZAK := Color("#F6C65B")
const CAPE := Color("#D9483F")
const CAPE_D := Color("#B93A35")
const VLEUGEL := Color("#C9A8E8")
const VLEUGEL_L := Color("#F6ECFF")
const VLEUGEL_STIP := Color("#F7A8CC")
const COWBOY := Color("#B9824F")
const COWBOY_D := Color("#8E5E38")
const MUTS := Color("#8F7BD0")
const MUTS_RAND := Color("#FFF1DC")
const KRANS := Color("#7CBF6A")
const ROL := Color("#5CC4D6")
const ROL_WIEL := Color("#F28BB0")
const KNUFFEL := Color("#F0B455")
const KNUFFEL_L := Color("#FBE3B0")

## the ten presents of 2026-12-31
const HELM := Color("#FFC928")
const HELM_D := Color("#F0A41A")
const HELM_L := Color("#FFE48A")
const HELM_LAMP := Color("#FFFFFF")
const FLES := Color("#FFD23C")
const FLES_D := Color("#3E4A5E")       ## the band, the straps and the tap
const FLES_L := Color("#FFF0B8")       ## its shoulder
const KOFFER := Color("#E2483F")
const KOFFER_L := Color("#FFE9C2")     ## the straps and the corners
const KOFFER_D := Color("#8C2F33")     ## the handle
const DOEK := Color("#35C2B4")
const DOEK_L := Color("#F4FFFB")
const SPIN := Color("#FF86BE")
const SPIN_L := Color("#FFC0DE")
const SPIN_VARKEN := Color("#7CC4F5")  ## pink on the pink pig vanishes, as the ball did
const SPIN_VARKEN_L := Color("#C4E6FF")
const SPIN_STOK := Color("#FFF7EC")
const KRAAG_A := Color("#EF4A4A")
const KRAAG_B := Color("#FFD84A")
const BRIL := Color("#F4502F")
const BRIL_GLAS := Color("#BDEBFA")
const HORLOGE := Color("#F5C03A")
const HORLOGE_D := Color("#C98F1E")
const HORLOGE_W := Color("#FFFDF4")
const WIJZER := Color("#3B3550")
const SKI := Color("#E8413C")
const SKI_L := Color("#FFF1DC")
const RUIMTE := Color("#EEF3FA")
const RUIMTE_O := Color("#F37A2B")
const RUIMTE_P := Color("#3C5FA8")
const KNOP_A := Color("#FF5A4A")
const KNOP_B := Color("#FFD84A")

## How many paws a guest stands on — shoes are sold one per paw.
static func poten_van(kind: String) -> int:
	return 2 if kind in ["gans", "pinguin"] else 4

## The slot a piece goes in ("" for a name the wardrobe does not know).
static func slot_van(naam: String) -> String:
	return str((KLEDING.get(naam, {}) as Dictionary).get("slot", ""))

## The fifteen poses (art-sound-rules.md §5).  All frame poses: real geometry,
## never a transform.
const POSE := {
	"rust":   {"hx": 0, "hy": 0, "oor": "rust", "staart": "mid", "mond": 0, "oog": 0, "stap": 0, "zit": 0, "lig": 0},
	"tril":   {"hx": 0, "hy": 0, "oor": "perk", "staart": "r", "mond": 0, "oog": 0, "stap": 0, "zit": 0, "lig": 0},
	"hap1":   {"hx": 1, "hy": -4, "oor": "vooruit", "staart": "l", "mond": 1, "oog": -1, "stap": 0, "zit": 0, "lig": 0},
	"hap2":   {"hx": 2, "hy": -7, "oor": "vooruit", "staart": "r", "mond": 1, "oog": -1, "stap": 0, "zit": 0, "lig": 0},
	"blijA":  {"hx": 0, "hy": 0, "oor": "perk", "staart": "l", "mond": 1, "oog": 1, "stap": 0, "zit": 0, "lig": 0},
	"blijB":  {"hx": 0, "hy": 2, "oor": "perk", "staart": "r", "mond": 1, "oog": 1, "stap": 0, "zit": 0, "lig": 0},
	"sip":    {"hx": 0, "hy": -1, "oor": "hang", "staart": "laag", "mond": 2, "oog": 2, "stap": 0, "zit": 0, "lig": 0},
	"zwaai":  {"hx": 0, "hy": 0, "oor": "rust", "staart": "l", "mond": 0, "oog": 0, "stap": 0, "zit": 0, "lig": 0},
	"kijk":   {"hx": -1, "hy": 1, "oor": "perk", "staart": "l", "mond": 0, "oog": 0, "stap": 0, "zit": 0, "lig": 0},
	"loopA":  {"hx": 1, "hy": 0, "oor": "rust", "staart": "l", "mond": 0, "oog": 0, "stap": 1, "zit": 0, "lig": 0},
	"loopB":  {"hx": 1, "hy": 0, "oor": "rust", "staart": "r", "mond": 0, "oog": 0, "stap": 2, "zit": 0, "lig": 0},
	"zit":    {"hx": 0, "hy": 1, "oor": "rust", "staart": "laag", "mond": 0, "oog": 0, "stap": 0, "zit": 1, "lig": 0},
	"zitsip": {"hx": 0, "hy": 0, "oor": "hang", "staart": "laag", "mond": 2, "oog": 2, "stap": 0, "zit": 1, "lig": 0},
	"lig":    {"hx": 0, "hy": -1, "oor": "hang", "staart": "laag", "mond": 0, "oog": 3, "stap": 0, "zit": 0, "lig": 1},
	"snuif":  {"hx": 1, "hy": -6, "oor": "vooruit", "staart": "mid", "mond": 0, "oog": -1, "stap": 0, "zit": 0, "lig": 0},
}
## Only these nine decide the canvas size of a card sprite.
const POSE_NAMEN := ["rust", "tril", "hap1", "hap2", "blijA", "blijB", "sip", "snuif", "loopA"]

## The frames of the arrival through the front door (owner, 2026-09-23: "een
## leuke animatie wanneer ze binnenkomen dat per dier anders is";
## art-sound-rules.md §5.2).  The cat slinks in low and stretches at the desk,
## the goose waddles in flapping its wings.  They are NOT in `POSE`: the
## fifteen there are the HTML's, each held against its golden plate, and these
## have no HTML original.  Same keys, plus two that only they use:
##   `buk`     the front sinks this many voxels at the nose while the rear
##             stays up (`bukken`, the mirror of `zitten`) — a stretch;
##   `vleugel` the goose's wings: 1 half raised, 2 raised high over the back.
const POSE_EXTRA := {
	"sluipA":   {"hx": 1, "hy": -2, "oor": "vooruit", "staart": "laag", "mond": 0, "oog": -1, "stap": 1, "zit": 0, "lig": 0, "buk": 2},
	"sluipB":   {"hx": 1, "hy": -2, "oor": "vooruit", "staart": "laag", "mond": 0, "oog": -1, "stap": 2, "zit": 0, "lig": 0, "buk": 2},
	"strek":    {"hx": 2, "hy": -2, "oor": "rust", "staart": "l", "mond": 1, "oog": 1, "stap": 0, "zit": 0, "lig": 0, "buk": 6},
	"fladder":  {"hx": 0, "hy": 1, "oor": "perk", "staart": "r", "mond": 1, "oog": 0, "stap": 0, "zit": 0, "lig": 0, "vleugel": 2},
	"fladderA": {"hx": 1, "hy": 0, "oor": "rust", "staart": "l", "mond": 0, "oog": 0, "stap": 1, "zit": 0, "lig": 0, "vleugel": 2},
	"fladderB": {"hx": 1, "hy": 0, "oor": "rust", "staart": "r", "mond": 0, "oog": 0, "stap": 2, "zit": 0, "lig": 0, "vleugel": 1},
	# The review of 2026-09-24 (owner: "Kun je alle animaties en personages
	# nakijken en verbeteren?").  These are DRAWN frames only: `World` shows
	# them in place of a plain `rust` or walking frame (`Dier.beeld`), while
	# the logical pose every game and test reads stays `rust` / `loopA` /
	# `loopB`.
	#   knipper   a blink: the eyes shut for two ticks now and then;
	#   loopM     the passing step between loopA and loopB, so a walk is a
	#             four-beat cycle (A, M, B, M) instead of two stiff stances;
	#   kwispelA/B  the tail swings left and right while a guest waits for you;
	#   sjokA/B   the sad walk out of a shop (owner, 2026-09-24: "het dier
	#             teleurgesteld de winkel uit ... en langzaam wegloopt"): head
	#             low, ears down, tail low, the corners of the mouth down.
	"knipper":  {"hx": 0, "hy": 0, "oor": "rust", "staart": "mid", "mond": 0, "oog": 3, "stap": 0, "zit": 0, "lig": 0},
	"loopM":    {"hx": 1, "hy": 1, "oor": "rust", "staart": "mid", "mond": 0, "oog": 0, "stap": 0, "zit": 0, "lig": 0},
	"kwispelA": {"hx": 0, "hy": 0, "oor": "perk", "staart": "l", "mond": 1, "oog": 0, "stap": 0, "zit": 0, "lig": 0},
	"kwispelB": {"hx": 0, "hy": 1, "oor": "perk", "staart": "r", "mond": 1, "oog": 0, "stap": 0, "zit": 0, "lig": 0},
	"sjokA":    {"hx": 1, "hy": -2, "oor": "hang", "staart": "laag", "mond": 2, "oog": 2, "stap": 1, "zit": 0, "lig": 0},
	"sjokB":    {"hx": 1, "hy": -2, "oor": "hang", "staart": "laag", "mond": 2, "oog": 2, "stap": 2, "zit": 0, "lig": 0},
}

## One pose by name: the HTML's fifteen first, then the arrival's; an unknown
## name is `rust`, as it always was.
static func pose_van(naam: String) -> Dictionary:
	return POSE.get(naam, POSE_EXTRA.get(naam, POSE["rust"]))

const POOT := 7                     ## the bottom layers that `liggen` squashes
const KOM_CX := 29.5
const KOM_CZ := 7.5
const KOM_R := 3.9
const KOM_H := 4
const KOM_VOOR := 38

# ------------------------------------------------------------------- gezicht

## Eyes: a block on both sides of the head, mirrored in z, with a white
## highlight on the top layer.
static func ogen(v: Array, p: Dictionary, x: int, y: int, z1: int, z2: int, o: Dictionary) -> void:
	var h: int = o.get("h", 2)
	var w: int = o.get("w", 2)
	var dik: int = o.get("dik", 2)
	var yy := y
	var kl := OOG
	var oog: int = p["oog"]
	if oog == 1:            # happy: squint
		yy = y + h - 1
		h = 1
	elif oog == 2:          # sad: half closed
		h = maxi(1, h - 1)
	elif oog == -1:         # looking at the bowl
		yy = y - 1
	elif oog == 3:          # asleep: a soft lash stroke, one voxel wider
		yy = y
		h = 1
		w = w + 1
		kl = NEUS
	ArtVorm.verf(v, x, x + dik - 1, yy, yy + h - 1, z1, z1 + w - 1, kl)
	ArtVorm.verf(v, x, x + dik - 1, yy, yy + h - 1, z2 - w + 1, z2, kl)
	if h > 1 and o.get("glans", true):
		ArtVorm.verf(v, x, x + dik - 1, yy + h - 1, yy + h - 1, z1, z1, WIT)
		ArtVorm.verf(v, x, x + dik - 1, yy + h - 1, yy + h - 1, z2, z2, WIT)

## Mouth: 1 = open (happy / biting), 2 = soft down-turned corners (sad).
## Never crying, never angry; the face must stay visible.
static func mond(v: Array, p: Dictionary, x: int, y: int, z1: int, z2: int, zacht: Color) -> void:
	var m: int = p["mond"]
	if m == 1:
		ArtVorm.verf(v, x, x + 1, y, y, z1 + 1, z2 - 1, NEUS)
	elif m == 2:
		ArtVorm.verf(v, x, x + 1, y, y, z1, z1, zacht)
		ArtVorm.verf(v, x, x + 1, y, y, z2, z2, zacht)

## Which leg steps forward: a diagonal gait (left-rear + right-front together).
static func duwen(stap: int) -> Array:
	var s := 1 if stap == 1 else (-1 if stap == 2 else 0)
	return [s, -s, -s, s]

# --------------------------------------------------------------- de vier dieren

static func hond(p: Dictionary) -> Array:
	var C: Dictionary = p.get("pal", PAL["hond"])
	var v: Array = []
	var hx: int = p["hx"]
	var hy: int = p["hy"]
	var tz := -2 if p["staart"] == "l" else (2 if p["staart"] == "r" else 0)
	var poot := [[5, 3], [5, 9], [13, 3], [13, 9]]
	var duw := duwen(p["stap"])
	for i in 4:
		var px: int = poot[i][0] + int(duw[i]) * 2
		var py := 1 if int(duw[i]) > 0 else 0
		var ph := 7 - py
		ArtVorm.bx(v, px, py, poot[i][1], 4, ph, 4, C["d"])
		ArtVorm.bx(v, px, py, poot[i][1], 5, 2, 4, C["l"])
		ArtVorm.verf(v, px, px + 4, py + 1, py + 1, poot[i][1] + 2, poot[i][1] + 2, C["d"])
	ArtVorm.ell(v, 10.5, 9.5, 7.5, 7.0, 4.4, 5.8, C["b"], {"e": 3.4, "ymin": 5})
	ArtVorm.verf(v, 14, 18, 5, 9, 3, 12, C["l"])
	if p["staart"] == "laag":
		ArtVorm.bx(v, 2, 7, 6, 3, 3, 3, C["d"])
		ArtVorm.bx(v, 0, 5, 6, 3, 3, 3, C["d"])
		ArtVorm.bx(v, 0, 4, 6, 2, 2, 3, C["l"])
	else:
		ArtVorm.bx(v, 3, 9, 6 + tz, 3, 3, 3, C["d"])
		ArtVorm.bx(v, 2, 12, 6 + tz, 3, 3, 3, C["d"])
		ArtVorm.bx(v, 1, 15, 6 + tz, 2, 3, 3, C["l"])
	ArtVorm.hals(v, 16, 12, 20 + hx, 15 + hy, 7.5, 2.8, 3.6, C["b"])
	ArtVorm.verf(v, 15, 16, 9, 12, 3, 12, BAND)
	ArtVorm.ell(v, 22 + hx, 17 + hy, 7.5, 4.4, 5.0, 5.6, C["b"], {"e": 3.2})
	ArtVorm.ell(v, 27 + hx, 15 + hy, 7.5, 2.4, 2.4, 3.4, C["l"], {"e": 2.8})
	ArtVorm.verf(v, 28 + hx, 29 + hx, 16 + hy, 17 + hy, 7, 8, NEUS)
	var oy := 17
	var ox := 21
	if p["oor"] == "perk":
		oy = 21
	elif p["oor"] == "hang":
		oy = 14
	elif p["oor"] == "vooruit":
		ox = 23
		oy = 18
	ArtVorm.ell(v, ox + hx, oy + hy, 0.6, 1.9, 3.4, 1.8, C["e"], {"e": 3.0})
	ArtVorm.ell(v, ox + hx, oy + hy, 14.4, 1.9, 3.4, 1.8, C["e"], {"e": 3.0})
	mond(v, p, 28 + hx, 14 + hy, 6, 9, C["d"])
	ogen(v, p, 25 + hx, 18 + hy, 4, 11, {"h": 2, "w": 2, "dik": 2})
	return v

static func poes(p: Dictionary) -> Array:
	var C: Dictionary = p.get("pal", PAL["poes"])
	var v: Array = []
	var hx: int = p["hx"]
	var hy: int = p["hy"]
	var tz := -2 if p["staart"] == "l" else (2 if p["staart"] == "r" else 0)
	var poot := [[6, 4], [6, 9], [13, 4], [13, 9]]
	var duw := duwen(p["stap"])
	for i in 4:
		var px: int = poot[i][0] + int(duw[i]) * 2
		var py := 1 if int(duw[i]) > 0 else 0
		var ph := 8 - py
		ArtVorm.bx(v, px, py, poot[i][1], 3, ph, 3, C["d"])
		ArtVorm.bx(v, px, py, poot[i][1], 4, 3, 3, C["l"])
		ArtVorm.verf(v, px, px + 3, py + 2, py + 2, poot[i][1] + 1, poot[i][1] + 1, C["d"])
	ArtVorm.ell(v, 10.5, 10.5, 7.5, 6.4, 4.2, 5.0, C["b"], {"e": 3.2, "ymin": 6})
	ArtVorm.verf(v, 14, 17, 6, 10, 4, 11, C["l"])
	if p["staart"] == "laag":
		ArtVorm.bx(v, 4, 8, 7, 3, 3, 3, C["b"])
		ArtVorm.bx(v, 2, 6, 7, 3, 3, 3, C["b"])
		ArtVorm.bx(v, 1, 5, 7, 2, 2, 3, C["l"])
	else:
		ArtVorm.bx(v, 4, 10, 6 + tz, 3, 4, 3, C["b"])
		ArtVorm.bx(v, 3, 13, 6 + tz, 3, 4, 3, C["b"])
		ArtVorm.bx(v, 3, 16, 6 + tz, 2, 3, 3, C["l"])
		ArtVorm.verf(v, 3, 6, 11, 11, 6 + tz, 8 + tz, C["d"])
		ArtVorm.verf(v, 3, 6, 14, 14, 6 + tz, 8 + tz, C["d"])
	ArtVorm.hals(v, 15, 12, 19 + hx, 15 + hy, 7.5, 2.4, 3.0, C["b"])
	ArtVorm.ell(v, 21 + hx, 16.5 + hy, 7.5, 3.8, 4.0, 4.8, C["b"], {"e": 3.2})
	ArtVorm.ell(v, 25.5 + hx, 14.5 + hy, 7.5, 1.8, 1.8, 3.2, C["l"], {"e": 2.8})
	ArtVorm.verf(v, 26 + hx, 27 + hx, 15 + hy, 15 + hy, 7, 8, C["e"])
	if p["oor"] == "hang":
		ArtVorm.bx(v, 17 + hx, 18 + hy, 2, 3, 2, 3, C["b"])
		ArtVorm.bx(v, 17 + hx, 18 + hy, 11, 3, 2, 3, C["b"])
		ArtVorm.verf(v, 18 + hx, 19 + hx, 18 + hy, 19 + hy, 2, 2, C["e"])
		ArtVorm.verf(v, 18 + hx, 19 + hx, 18 + hy, 19 + hy, 13, 13, C["e"])
	else:
		var eo := 1 if p["oor"] == "perk" else 0
		var ex := 20 if p["oor"] == "vooruit" else 18
		ArtVorm.punt(v, ex + hx, 18 + eo + hy, 4, 3, 5, 3, C["b"])
		ArtVorm.punt(v, ex + hx, 18 + eo + hy, 9, 3, 5, 3, C["b"])
		ArtVorm.verf(v, ex + 1 + hx, ex + 1 + hx, 18 + eo + hy, 21 + eo + hy, 4, 5, C["e"])
		ArtVorm.verf(v, ex + 1 + hx, ex + 1 + hx, 18 + eo + hy, 21 + eo + hy, 9, 10, C["e"])
	mond(v, p, 26 + hx, 13 + hy, 6, 9, C["d"])
	ogen(v, p, 24 + hx, 17 + hy, 4, 11, {"h": 2, "w": 2, "dik": 2})
	return v

static func konijn(p: Dictionary) -> Array:
	var C: Dictionary = p.get("pal", PAL["konijn"])
	var v: Array = []
	var hx: int = p["hx"]
	var hy: int = p["hy"]
	var tz := -1 if p["staart"] == "l" else (1 if p["staart"] == "r" else 0)
	var hs := 2 if p["stap"] == 1 else (-1 if p["stap"] == 2 else 0)
	var vy := 2 if p["stap"] == 1 else 0
	ArtVorm.bx(v, 5 + hs, 0, 3, 7, 3, 4, C["l"])
	ArtVorm.bx(v, 5 + hs, 0, 9, 7, 3, 4, C["l"])
	ArtVorm.verf(v, 5 + hs, 11 + hs, 2, 2, 5, 5, C["d"])
	ArtVorm.verf(v, 5 + hs, 11 + hs, 2, 2, 11, 11, C["d"])
	ArtVorm.ell(v, 9 + hs, 5, 4.8, 3.5, 3.7, 2.3, C["b"], {"e": 3.0, "ymin": 2})
	ArtVorm.ell(v, 9 + hs, 5, 10.2, 3.5, 3.7, 2.3, C["b"], {"e": 3.0, "ymin": 2})
	ArtVorm.bx(v, 14, vy, 4, 3, 7 - vy, 3, C["b"])
	ArtVorm.bx(v, 14, vy, 9, 3, 7 - vy, 3, C["b"])
	ArtVorm.bx(v, 14, vy, 4, 4, 2, 3, C["l"])
	ArtVorm.bx(v, 14, vy, 9, 4, 2, 3, C["l"])
	ArtVorm.ell(v, 11, 10, 7.5, 6.2, 5.0, 5.2, C["b"], {"e": 3.2, "ymin": 5})
	ArtVorm.verf(v, 14, 18, 5, 10, 4, 11, C["l"])
	ArtVorm.ell(v, 3.2, 9.5 if p["staart"] == "laag" else 12.0, 7.5 + tz, 2.3, 2.3, 2.3, C["l"], {"e": 3.0})
	ArtVorm.hals(v, 15, 13, 19 + hx, 16 + hy, 7.5, 2.6, 3.2, C["b"])
	ArtVorm.ell(v, 21 + hx, 17 + hy, 7.5, 4.2, 4.4, 5.2, C["b"], {"e": 3.2})
	ArtVorm.ell(v, 25.5 + hx, 15 + hy, 7.5, 1.8, 1.8, 3.0, C["l"], {"e": 2.8})
	ArtVorm.verf(v, 26 + hx, 27 + hx, 15 + hy, 15 + hy, 7, 8, C["e"])
	ArtVorm.verf(v, 26 + hx, 27 + hx, 13 + hy, 13 + hy, 7, 8, WIT)
	if p["lig"]:
		ArtVorm.ell(v, 15 + hx, 16, 2.4, 4.8, 1.6, 1.6, C["d"], {"e": 3.0})
		ArtVorm.ell(v, 15 + hx, 16, 12.6, 4.8, 1.6, 1.6, C["d"], {"e": 3.0})
		ArtVorm.verf(v, 12 + hx, 18 + hx, 17, 17, 2, 3, C["e"])
		ArtVorm.verf(v, 12 + hx, 18 + hx, 17, 17, 12, 13, C["e"])
	elif p["oor"] == "hang":
		ArtVorm.ell(v, 18 + hx, 13 + hy, 1.6, 1.8, 4.6, 1.6, C["d"], {"e": 3.0})
		ArtVorm.ell(v, 18 + hx, 13 + hy, 13.4, 1.8, 4.6, 1.6, C["d"], {"e": 3.0})
		ArtVorm.verf(v, 19 + hx, 20 + hx, 9 + hy, 17 + hy, 0, 1, C["e"])
		ArtVorm.verf(v, 19 + hx, 20 + hx, 9 + hy, 17 + hy, 14, 15, C["e"])
	else:
		var ox := 22 if p["oor"] == "vooruit" else 19
		var oh := 5.0 if p["oor"] == "perk" else 4.4
		ArtVorm.ell(v, ox + hx, 19 + oh + hy, 4.4, 1.8, oh, 1.6, C["d"], {"e": 3.0})
		ArtVorm.ell(v, ox + hx, 19 + oh + hy, 10.6, 1.8, oh, 1.6, C["d"], {"e": 3.0})
		ArtVorm.verf(v, ox + 1 + hx, ox + 1 + hx, 18 + hy, 28 + hy, 4, 5, C["e"])
		ArtVorm.verf(v, ox + 1 + hx, ox + 1 + hx, 18 + hy, 28 + hy, 10, 11, C["e"])
	mond(v, p, 26 + hx, 13 + hy, 6, 9, C["d"])
	ogen(v, p, 24 + hx, 18 + hy, 4, 11, {"h": 2, "w": 2, "dik": 2})
	return v

static func gans(p: Dictionary) -> Array:
	var C: Dictionary = p.get("pal", PAL["gans"])
	var v: Array = []
	var hx := JsGetal.rond(float(p["hx"]) * 2.5)
	var hy: int = JsGetal.rond(float(p["hy"]) * 2.2) if int(p["hy"]) < 0 else int(p["hy"])
	var tz := -1 if p["staart"] == "l" else (1 if p["staart"] == "r" else 0)
	var gs := 2 if p["stap"] == 1 else (-2 if p["stap"] == 2 else 0)
	ArtVorm.bx(v, 8 + gs, 0, 3, 5, 1, 3, C["e"])
	ArtVorm.bx(v, 8 - gs, 0, 10, 5, 1, 3, C["e"])
	ArtVorm.bx(v, 9 + gs, 1, 4, 2, 7, 2, C["e"])
	ArtVorm.bx(v, 9 - gs, 1, 10, 2, 7, 2, C["e"])
	ArtVorm.ell(v, 10, 10.5, 7.5, 6.2, 4.6, 5.2, C["b"], {"e": 3.0, "ymin": 5})
	var vleugel := int(p.get("vleugel", 0))
	if vleugel > 0:
		# flapping (the arrival, POSE_EXTRA): the wings rise over the back and
		# spread a voxel wider, their dark feather tips on top
		var hy_v := 14.0 if vleugel == 1 else 18.5
		var uit := 1.2 if vleugel == 1 else 0.0
		var ry := 3.2 if vleugel == 1 else 3.8
		ArtVorm.ell(v, 9.5, hy_v, uit, 4.6, ry, 1.4, C["b"], {"e": 3.0})
		ArtVorm.ell(v, 9.5, hy_v, 15.0 - uit, 4.6, ry, 1.4, C["b"], {"e": 3.0})
		var top := JsGetal.rond(hy_v + ry - 1.0)
		ArtVorm.verf(v, 5, 14, top, top + 2, -2, 2, C["d"])
		ArtVorm.verf(v, 5, 14, top, top + 2, 13, 17, C["d"])
	else:
		var wy := 11.5 if p["oor"] == "perk" else (9.5 if p["oor"] == "hang" else 10.5)
		ArtVorm.ell(v, 10, wy, 2.0, 4.6, 3.0, 1.5, C["b"], {"e": 3.0})
		ArtVorm.ell(v, 10, wy, 13.0, 4.6, 3.0, 1.5, C["b"], {"e": 3.0})
		ArtVorm.verf(v, 8, 13, wy - 1, wy - 1, 1, 2, C["d"])
		ArtVorm.verf(v, 8, 13, wy - 1, wy - 1, 13, 14, C["d"])
	ArtVorm.punt(v, 3, 9 if p["staart"] == "laag" else 11, 6 + tz, 3, 3, 4, C["b"])
	var ky := 21 + hy
	ArtVorm.hals(v, 14, 13, 19 + hx, ky + 1, 7.5, 1.9, 2.2, C["b"])
	ArtVorm.ell(v, 19 + hx, ky + 3, 7.5, 2.8, 2.8, 3.0, C["b"], {"e": 2.8})
	ArtVorm.bx(v, 21 + hx, ky + 2, 6, 3, 2, 4, C["e"])
	ArtVorm.verf(v, 23 + hx, 23 + hx, ky + 3, ky + 3, 7, 7, C["d"])
	if p["mond"] == 1:
		ArtVorm.bx(v, 21 + hx, ky + 1, 6, 3, 1, 4, C["e"])
	elif p["mond"] == 2:
		ArtVorm.verf(v, 23 + hx, 23 + hx, ky + 2, ky + 2, 6, 9, C["d"])
	ogen(v, p, 20 + hx, ky + 4, 5, 10, {"h": 1, "w": 1, "dik": 2})
	return v

# ------------------------------------------------- de twee van 2026-10-07

## The fox: the dog's skeleton (same paws, neck and head place, so the dog's
## wardrobe anchors serve it) in orange-red with a white chest, a long pointed
## muzzle, tall pointed ears with dark tips, dark socks and a bushy tail with a
## white tip.  No HTML original: no golden plate in `tests/gouden`.
static func vos(p: Dictionary) -> Array:
	var C: Dictionary = p.get("pal", PAL["vos"])
	var v: Array = []
	var hx: int = p["hx"]
	var hy: int = p["hy"]
	var tz := -2 if p["staart"] == "l" else (2 if p["staart"] == "r" else 0)
	var poot := [[5, 3], [5, 9], [13, 3], [13, 9]]
	var duw := duwen(p["stap"])
	for i in 4:
		var px: int = poot[i][0] + int(duw[i]) * 2
		var py := 1 if int(duw[i]) > 0 else 0
		var ph := 7 - py
		ArtVorm.bx(v, px, py, poot[i][1], 3, ph, 4, C["d"])
		ArtVorm.bx(v, px, py, poot[i][1], 4, 2, 4, C["e"])
	ArtVorm.ell(v, 10.5, 9.5, 7.5, 6.8, 4.0, 5.4, C["b"], {"e": 3.4, "ymin": 5})
	ArtVorm.verf(v, 14, 18, 5, 9, 4, 11, C["l"])
	if p["staart"] == "laag":
		ArtVorm.bx(v, 2, 6, 6, 3, 3, 4, C["b"])
		ArtVorm.bx(v, 0, 4, 6, 3, 3, 4, C["b"])
		ArtVorm.verf(v, 0, 0, 4, 6, 6, 9, C["l"])
	else:
		ArtVorm.bx(v, 3, 8, 5 + tz, 3, 4, 4, C["b"])
		ArtVorm.bx(v, 1, 11, 5 + tz, 3, 4, 4, C["b"])
		ArtVorm.bx(v, 0, 14, 5 + tz, 3, 3, 4, C["l"])
	ArtVorm.hals(v, 16, 12, 20 + hx, 15 + hy, 7.5, 2.6, 3.4, C["b"])
	ArtVorm.ell(v, 22 + hx, 17 + hy, 7.5, 4.4, 4.8, 5.4, C["b"], {"e": 3.2})
	# the white cheeks under the eyes, the fox's mask
	ArtVorm.verf(v, 24 + hx, 27 + hx, 12 + hy, 15 + hy, 1, 14, C["l"])
	# the muzzle tapers to the nose: a white base and a narrower tip
	ArtVorm.ell(v, 26.8 + hx, 14.6 + hy, 7.5, 2.4, 2.0, 2.6, C["l"], {"e": 2.8})
	ArtVorm.bx(v, 28 + hx, 14 + hy, 6, 2, 2, 4, C["l"])
	ArtVorm.verf(v, 29 + hx, 29 + hx, 15 + hy, 15 + hy, 7, 8, NEUS)
	if p["oor"] == "hang":
		ArtVorm.bx(v, 19 + hx, 17 + hy, 1, 3, 2, 3, C["d"])
		ArtVorm.bx(v, 19 + hx, 17 + hy, 11, 3, 2, 3, C["d"])
	else:
		var ox := 22 if p["oor"] == "vooruit" else 20
		var oy := 21 if p["oor"] == "perk" else 20
		ArtVorm.punt(v, ox + hx, oy + hy, 3, 3, 5, 3, C["b"])
		ArtVorm.punt(v, ox + hx, oy + hy, 9, 3, 5, 3, C["b"])
		ArtVorm.verf(v, ox + hx, ox + 2 + hx, oy + 3 + hy, oy + 4 + hy, 3, 5, C["e"])
		ArtVorm.verf(v, ox + hx, ox + 2 + hx, oy + 3 + hy, oy + 4 + hy, 9, 11, C["e"])
	mond(v, p, 29 + hx, 14 + hy, 6, 9, C["d"])
	ogen(v, p, 25 + hx, 18 + hy, 4, 11, {"h": 2, "w": 2, "dik": 2})
	return v

## The pig: round and low on short legs with dark trotters, a flat snout with
## two nostrils, floppy ears and a curly tail.  Same paw places as the dog, so
## `Art.DIER_ANKER` holds; the head sits two voxels lower than the dog's
## (`ankers`, `_kop_vrij` and `_ogen_van` carry its own numbers).
static func varken(p: Dictionary) -> Array:
	var C: Dictionary = p.get("pal", PAL["varken"])
	var v: Array = []
	var hx: int = p["hx"]
	var hy: int = p["hy"]
	var tz := -1 if p["staart"] == "l" else (1 if p["staart"] == "r" else 0)
	var poot := [[5, 3], [5, 9], [13, 3], [13, 9]]
	var duw := duwen(p["stap"])
	for i in 4:
		var px: int = poot[i][0] + int(duw[i]) * 2
		var py := 1 if int(duw[i]) > 0 else 0
		var ph := 6 - py
		ArtVorm.bx(v, px, py, poot[i][1], 4, ph, 4, C["b"])
		ArtVorm.bx(v, px, py, poot[i][1], 4, 1, 4, C["d"])
	ArtVorm.ell(v, 11.0, 9.0, 7.5, 7.6, 5.2, 6.4, C["b"], {"e": 3.2, "ymin": 4})
	ArtVorm.verf(v, 14, 18, 5, 9, 4, 11, C["l"])
	var sy := 9 if p["staart"] == "laag" else 11
	ArtVorm.bx(v, 1, sy, 7 + tz, 2, 1, 2, C["d"])
	ArtVorm.bx(v, 0, sy + 1, 7 + tz, 1, 2, 2, C["d"])
	ArtVorm.bx(v, 1, sy + 3, 7 + tz, 2, 1, 2, C["d"])
	ArtVorm.bx(v, 2, sy + 2, 7 + tz, 1, 1, 2, C["d"])
	ArtVorm.hals(v, 16, 11, 19 + hx, 13 + hy, 7.5, 3.2, 4.0, C["b"])
	ArtVorm.ell(v, 22 + hx, 15 + hy, 7.5, 4.4, 4.2, 5.4, C["b"], {"e": 3.2})
	ArtVorm.bx(v, 26 + hx, 13 + hy, 5, 3, 4, 6, C["e"])
	ArtVorm.verf(v, 28 + hx, 28 + hx, 15 + hy, 15 + hy, 6, 6, NEUS)
	ArtVorm.verf(v, 28 + hx, 28 + hx, 15 + hy, 15 + hy, 9, 9, NEUS)
	var ox := 22 if p["oor"] == "vooruit" else 20
	var oy := 18
	if p["oor"] == "perk":
		oy = 19
	elif p["oor"] == "hang":
		oy = 16
	ArtVorm.punt(v, ox + hx, oy + hy, 1, 3, 3, 3, C["b"])
	ArtVorm.punt(v, ox + hx, oy + hy, 11, 3, 3, 3, C["b"])
	ArtVorm.verf(v, ox + 1 + hx, ox + 1 + hx, oy + hy, oy + 1 + hy, 1, 2, C["e"])
	ArtVorm.verf(v, ox + 1 + hx, ox + 1 + hx, oy + hy, oy + 1 + hy, 12, 13, C["e"])
	mond(v, p, 28 + hx, 13 + hy, 6, 9, C["d"])
	ogen(v, p, 25 + hx, 17 + hy, 4, 11, {"h": 2, "w": 2, "dik": 2})
	return v

# ------------------------------------------------- de vier van 2026-12-28

## The bear: the dog's skeleton made stocky — thick legs, a deep round body, a
## big round head with a short light muzzle, round ears ON TOP of the head with
## a light inside, and a stub of a tail.  Chocolate brown with a cream belly.
static func beer(p: Dictionary) -> Array:
	var C: Dictionary = p.get("pal", PAL["beer"])
	var v: Array = []
	var hx: int = p["hx"]
	var hy: int = p["hy"]
	var tz := -1 if p["staart"] == "l" else (1 if p["staart"] == "r" else 0)
	var poot := [[5, 3], [5, 9], [13, 3], [13, 9]]
	var duw := duwen(p["stap"])
	for i in 4:
		var px: int = poot[i][0] + int(duw[i]) * 2
		var py := 1 if int(duw[i]) > 0 else 0
		var ph := 7 - py
		ArtVorm.bx(v, px, py, poot[i][1], 5, ph, 4, C["d"])
		ArtVorm.bx(v, px, py, poot[i][1], 6, 2, 4, C["d"])
		# the pads of the paw: a light toe line
		ArtVorm.verf(v, px + 5, px + 5, py, py, poot[i][1] + 1, poot[i][1] + 2, C["e"])
	ArtVorm.ell(v, 11.0, 10.0, 7.5, 7.4, 5.2, 6.4, C["b"], {"e": 3.2, "ymin": 5})
	ArtVorm.verf(v, 14, 18, 5, 9, 5, 10, C["e"])
	ArtVorm.ell(v, 3.6, 9.0 if p["staart"] == "laag" else 11.0, 7.5 + tz, 1.7, 1.9, 1.7, C["d"], {"e": 2.6})
	ArtVorm.hals(v, 16, 13, 20 + hx, 16 + hy, 7.5, 3.4, 4.2, C["b"])
	ArtVorm.ell(v, 22 + hx, 18 + hy, 7.5, 4.8, 5.0, 6.0, C["b"], {"e": 3.0})
	ArtVorm.ell(v, 27 + hx, 16 + hy, 7.5, 2.4, 2.2, 3.2, C["l"], {"e": 2.6})
	ArtVorm.verf(v, 28 + hx, 29 + hx, 17 + hy, 18 + hy, 7, 8, NEUS)
	var ox := 21
	var oy := 23
	if p["oor"] == "perk":
		oy = 24
	elif p["oor"] == "hang":
		oy = 22
	elif p["oor"] == "vooruit":
		ox = 22
	# round ears on top of the head, the light inside on their front face
	for oz in [3, 10]:
		var n0 := v.size()
		ArtVorm.ell(v, ox + hx, oy + hy, oz + 1.0, 1.6, 2.6, 2.4, C["d"], {"e": 2.6})
		for i in range(n0, v.size()):
			var q: Dictionary = v[i]
			if int(q["z"]) >= oz and int(q["z"]) <= oz + 2 and int(q["y"]) <= oy + hy + 1:
				q["k"] = C["e"]
	mond(v, p, 28 + hx, 14 + hy, 6, 9, C["d"])
	ogen(v, p, 25 + hx, 19 + hy, 4, 11, {"h": 2, "w": 2, "dik": 2})
	return v

## The frog: low and wide, its rear on folded hind legs with long flat feet,
## its front up on two thin arms; a broad head without a neck, a cream throat
## and a wide mouth line round the front, and two eye bulges ON TOP of the
## head, white with a dark pupil.  No ears, no tail.  It hops like the rabbit.
static func kikker(p: Dictionary) -> Array:
	var C: Dictionary = p.get("pal", PAL["kikker"])
	var v: Array = []
	var hx: int = p["hx"]
	var hy: int = p["hy"]
	var hs := 2 if p["stap"] == 1 else (-1 if p["stap"] == 2 else 0)
	var vy := 2 if p["stap"] == 1 else 0
	for fz in [1, 12]:
		ArtVorm.bx(v, 7 + hs, 0, fz, 7, 1, 3, C["d"])
		ArtVorm.bx(v, 7 + hs, 1, fz, 4, 1, 3, C["d"])
		ArtVorm.bx(v, 13 + hs, 0, fz, 1, 1, 3, C["l"])
	ArtVorm.ell(v, 8.0 + hs, 4.4, 3.8, 3.8, 3.4, 2.2, C["d"], {"e": 2.8, "ymin": 2})
	ArtVorm.ell(v, 8.0 + hs, 4.4, 11.2, 3.8, 3.4, 2.2, C["d"], {"e": 2.8, "ymin": 2})
	ArtVorm.ell(v, 11.0, 7.0, 7.5, 7.0, 5.0, 6.0, C["b"], {"e": 2.8, "ymin": 2})
	ArtVorm.verf(v, 14, 19, 2, 7, 4, 11, C["l"])
	for az in [3, 11]:
		ArtVorm.bx(v, 16, vy, az, 2, 7 - vy, 2, C["d"])
		ArtVorm.bx(v, 16, vy, az - 1 if az < 7 else az, 4, 1, 3, C["d"])
		ArtVorm.bx(v, 19, vy, az - 1 if az < 7 else az, 1, 1, 3, C["l"])
	# the head: broad and flat, straight onto the body
	var kx := 20 + hx
	var ky := 11 + hy
	ArtVorm.ell(v, kx, ky, 7.5, 5.2, 4.4, 6.2, C["b"], {"e": 2.8})
	# the cream lower jaw and throat, and the mouth line over it
	var open: bool = p["mond"] == 1
	for q in v:
		if int(q["x"]) < kx - 1 or int(q["y"]) > ky - 1 or int(q["y"]) < ky - 5:
			continue
		if int(q["x"]) >= kx + 1 and int(q["y"]) == ky - 1:
			q["k"] = C["e"] if open else C["d"]
		elif int(q["x"]) >= kx + 1 and open and int(q["y"]) == ky - 2:
			q["k"] = C["e"]
		elif int(q["x"]) >= kx:
			q["k"] = C["l"]
	if p["mond"] == 2:
		# sad: the corners of the mouth turn down
		ArtVorm.verf(v, kx + 1, kx + 2, ky - 2, ky - 2, 0, 15, C["d"])
	# two nostrils
	ArtVorm.verf(v, kx + 4, kx + 5, ky + 1, ky + 1, 6, 6, C["d"])
	ArtVorm.verf(v, kx + 4, kx + 5, ky + 1, ky + 1, 9, 9, C["d"])
	# the eye bulges
	var n0 := v.size()
	ArtVorm.ell(v, kx + 1, ky + 4.4, 3.6, 2.4, 2.4, 2.4, C["b"], {"e": 2.4})
	ArtVorm.ell(v, kx + 1, ky + 4.4, 11.4, 2.4, 2.4, 2.4, C["b"], {"e": 2.4})
	if int(p["oog"]) != 3:
		for i in range(n0, v.size()):
			if int(v[i]["x"]) >= kx + 2 and int(v[i]["y"]) >= ky + 3 and int(v[i]["y"]) <= ky + 5:
				v[i]["k"] = WIT
	ogen(v, p, kx + 2, ky + 4, 3, 12, {"h": 2, "w": 2, "dik": 2, "glans": false})
	return v

## Where the penguin's head is: it stands upright, so a bite or a sniff is a
## BOW — the body leans forward (`lean` voxels at its top) and the head comes
## forward and down in front of the chest.  [kx, ky, lean].
static func _pinguin_kop(p: Dictionary) -> Array:
	var hy := int(p["hy"])
	var lean := JsGetal.rond(-hy * 0.8) if hy < 0 else 0
	var kx := 12 + int(p["hx"]) * 2 + lean
	var ky := 19 + (JsGetal.rond(hy * 1.5) if hy < 0 else hy)
	return [kx, ky, lean]

## The penguin: UPRIGHT on two flat orange feet, an egg of slate blue with a
## white belly and a white face under a dark cap, a small orange beak and a
## flipper on each side.  Two legs, like the goose (`poten_van`).
static func pinguin(p: Dictionary) -> Array:
	var C: Dictionary = p.get("pal", PAL["pinguin"])
	var v: Array = []
	var k := _pinguin_kop(p)
	var kx: int = k[0]
	var ky: int = k[1]
	var lean: int = k[2]
	var tz := -1 if p["staart"] == "l" else (1 if p["staart"] == "r" else 0)
	var gs := 2 if p["stap"] == 1 else (-2 if p["stap"] == 2 else 0)
	ArtVorm.bx(v, 10 + gs, 0, 3, 5, 1, 4, C["e"])
	ArtVorm.bx(v, 10 - gs, 0, 9, 5, 1, 4, C["e"])
	ArtVorm.bx(v, 10 + gs, 1, 4, 3, 1, 2, C["e"])
	ArtVorm.bx(v, 10 - gs, 1, 10, 3, 1, 2, C["e"])
	var n0 := v.size()
	ArtVorm.ell(v, 11.0, 9.5, 7.5, 4.6, 8.5, 5.6, C["b"], {"e": 2.6, "ymin": 2})
	# the white belly: a rounded bib on the front
	for i in range(n0, v.size()):
		var q: Dictionary = v[i]
		var dz := (float(q["z"]) - 7.5) / 4.2
		var dy := (float(q["y"]) - 8.0) / 7.0
		if int(q["x"]) >= 12 and dz * dz + dy * dy <= 1.0:
			q["k"] = C["l"]
	# the little tail
	ArtVorm.punt(v, 4, 2 if p["staart"] == "laag" else 3, 6 + tz, 3, 2, 3, C["d"])
	# the flippers: down along the sides, lifted when it is glad
	var wy := 10.0
	var uit := 0.0
	if p["oor"] == "perk":
		wy = 11.5
		uit = 1.0
	elif p["oor"] == "hang":
		wy = 9.0
	if int(p.get("vleugel", 0)) > 0:
		wy = 12.0 + int(p["vleugel"])
		uit = 1.0 + int(p["vleugel"])
	ArtVorm.ell(v, 10.5, wy, 1.6 - uit, 2.4, 4.6, 1.1, C["d"], {"e": 2.6})
	ArtVorm.ell(v, 10.5, wy, 13.4 + uit, 2.4, 4.6, 1.1, C["d"], {"e": 2.6})
	if lean > 0:
		for i in range(n0, v.size()):
			v[i]["x"] = int(v[i]["x"]) + JsGetal.rond(lean * float(v[i]["y"]) / 18.0)
		ArtVorm.hals(v, 12 + lean, 15, kx, ky, 7.5, 3.0, 3.8, C["b"])
	# the head: a dark cap over a white face
	n0 = v.size()
	ArtVorm.ell(v, kx, ky + 0.5, 7.5, 3.9, 3.7, 4.5, C["b"], {"e": 2.6})
	for i in range(n0, v.size()):
		var q: Dictionary = v[i]
		if int(q["x"]) >= kx + 1 and int(q["y"]) <= ky + 2 and int(q["z"]) >= 4 and int(q["z"]) <= 11:
			q["k"] = C["l"]
	ArtVorm.bx(v, kx + 3, ky - 1, 6, 3, 2, 4, C["e"])
	ArtVorm.bx(v, kx + 6, ky - 1, 7, 1, 1, 2, C["e"])
	if p["mond"] == 1:
		ArtVorm.bx(v, kx + 3, ky - 2, 6, 3, 1, 4, C["e"])
	elif p["mond"] == 2:
		ArtVorm.verf(v, kx + 5, kx + 5, ky - 1, ky - 1, 6, 9, C["d"])
	ogen(v, p, kx + 2, ky + 1, 5, 10, {"h": 2, "w": 1, "dik": 2})
	return v

## The trunk of the elephant, as three points [root, bend, tip]: it hangs down
## in a curve, reaches into the bowl when it eats, and goes UP when it is glad.
static func _slurf(p: Dictionary) -> Array:
	var hx := int(p["hx"])
	var hy := int(p["hy"])
	var a := Vector2(25 + hx, 16 + hy)
	if int(p["mond"]) == 1 and int(p["oog"]) == 1:
		return [a, Vector2(28.5 + hx, 17.0 + hy), Vector2(29.5 + hx, 23.0 + hy)]
	return [a, Vector2(27.0 + hx, maxf(5.0, 10.0 + hy)), Vector2(26.4 + hx, maxf(3.0, 4.0 + hy))]

## The elephant: sky blue, stout legs with light toenails, a deep body, a big
## head with a TRUNK, two small white tusks, and large flat ears with a pink
## inside that hang beside the head.  A thin tail with a tuft.
static func olifant(p: Dictionary) -> Array:
	var C: Dictionary = p.get("pal", PAL["olifant"])
	var v: Array = []
	var hx: int = p["hx"]
	var hy: int = p["hy"]
	var tz := -1 if p["staart"] == "l" else (1 if p["staart"] == "r" else 0)
	var poot := [[5, 3], [5, 9], [13, 3], [13, 9]]
	var duw := duwen(p["stap"])
	for i in 4:
		var px: int = poot[i][0] + int(duw[i]) * 2
		var py := 1 if int(duw[i]) > 0 else 0
		var ph := 7 - py
		ArtVorm.bx(v, px, py, poot[i][1], 5, ph, 4, C["d"])
		ArtVorm.verf(v, px + 4, px + 4, py, py, poot[i][1], poot[i][1] + 3, C["l"])
	ArtVorm.ell(v, 11.0, 10.5, 7.5, 7.6, 5.4, 6.4, C["b"], {"e": 3.2, "ymin": 5})
	var sy := 6 if p["staart"] == "laag" else 8
	ArtVorm.bx(v, 2, sy + 1, 7 + tz, 1, 5, 1, C["d"])
	ArtVorm.bx(v, 1, sy - 1, 7 + tz, 2, 2, 2, C["d"])
	ArtVorm.hals(v, 16, 13, 20 + hx, 16 + hy, 7.5, 3.4, 4.2, C["b"])
	# the far ear first, then the head, then the near ear over it
	var oy := 17.0
	var ox := 18.0
	var flap := 0.0
	if p["oor"] == "perk":
		oy = 18.0
		flap = 1.0
	elif p["oor"] == "hang":
		oy = 15.5
	elif p["oor"] == "vooruit":
		ox = 19.5
	ArtVorm.ell(v, ox + hx, oy + hy, 1.0 - flap, 3.2, 4.4, 1.5, C["d"], {"e": 3.0})
	ArtVorm.ell(v, 22 + hx, 18 + hy, 7.5, 4.8, 5.2, 5.6, C["b"], {"e": 3.0})
	var n0 := v.size()
	ArtVorm.ell(v, ox + hx, oy + hy, 14.0 + flap, 3.2, 4.4, 1.5, C["d"], {"e": 3.0})
	# the pink inside shows on the near ear's outer face and on the front rim
	# of both
	var zmax := -1
	for i in range(n0, v.size()):
		zmax = maxi(zmax, int(v[i]["z"]))
	for i in range(n0, v.size()):
		var q: Dictionary = v[i]
		if int(q["z"]) == zmax and absf(float(q["x"]) - ox - hx) <= 1.6 \
				and absf(float(q["y"]) - oy - hy) <= 2.6:
			q["k"] = C["e"]
	# the trunk
	var s := _slurf(p)
	ArtVorm.hals(v, s[0].x, s[0].y, s[1].x, s[1].y, 7.5, 1.7, 2.1, C["b"])
	ArtVorm.hals(v, s[1].x, s[1].y, s[2].x, s[2].y, 7.5, 1.3, 1.7, C["d"])
	# two small tusks beside its root
	ArtVorm.bx(v, 24 + hx, 13 + hy, 4, 3, 2, 2, WIT)
	ArtVorm.bx(v, 24 + hx, 13 + hy, 10, 3, 2, 2, WIT)
	mond(v, p, 25 + hx, 13 + hy, 6, 9, C["d"])
	ogen(v, p, 25 + hx, 19 + hy, 4, 11, {"h": 2, "w": 2, "dik": 2})
	return v

static func soort(kind: String, p: Dictionary) -> Array:
	match kind:
		"poes": return poes(p)
		"konijn": return konijn(p)
		"gans": return gans(p)
		"vos": return vos(p)
		"varken": return varken(p)
		"beer": return beer(p)
		"kikker": return kikker(p)
		"pinguin": return pinguin(p)
		"olifant": return olifant(p)
		_: return hond(p)

# ------------------------------------------------------------- zitten / liggen

## Sitting: the rear sinks, the head stays up.  No second model per species.
static func zitten(v: Array) -> Array:
	var x0 := 1 << 30
	var x1 := -(1 << 30)
	for p in v:
		x0 = mini(x0, p["x"])
		x1 = maxi(x1, p["x"])
	var sp := maxi(1, x1 - x0)
	for p in v:
		var t := float(p["x"] - x0) / float(sp)
		var zak := JsGetal.rond((1.0 - t) * (1.0 - t) * 5.0)
		p["y"] = maxi(0, p["y"] - zak)
	return v

## Lying: the bottom POOT layers are squashed to 30 %, everything above shifts
## down with them.  Light is baked AFTER this step, so no shadow falls wrong.
static func liggen(v: Array) -> Array:
	var plat := JsGetal.rond(POOT * 0.3)
	for p in v:
		var y: int = p["y"]
		p["y"] = JsGetal.rond(y * 0.3) if y <= POOT else y - POOT + plat
	return v

## Stretching (the arrival's `buk`, POSE_EXTRA): the mirror of `zitten` — the
## FRONT sinks, up to `buk` voxels at the nose, and the rear stays where it is,
## so the front paws flatten on the floor and the back slopes up to the tail.
static func bukken(v: Array, buk: float) -> Array:
	var x0 := 1 << 30
	var x1 := -(1 << 30)
	for p in v:
		x0 = mini(x0, p["x"])
		x1 = maxi(x1, p["x"])
	var sp := maxi(1, x1 - x0)
	for p in v:
		var t := float(p["x"] - x0) / float(sp)
		var zak := JsGetal.rond(t * t * buk)
		p["y"] = maxi(0, p["y"] - zak)
	return v

# ----------------------------------------------------------------- accessoires

## Where the head `[mid-x, top-y, rx, rz]` and the neck `[x0, y0, x1, y1,
## radius, depth, place on the neck axis, extra thickness]` of this species sit
## in this pose — exactly the numbers of the model functions above, the goose's
## hx/hy rewrite included, so the outfit moves with biting and sniffing.
static func ankers(kind: String, p: Dictionary) -> Dictionary:
	var hx: int = p["hx"]
	var hy: int = p["hy"]
	if kind == "poes":
		return {"kop": [22 + hx, 20.5 + hy, 3.8, 4.8],
			"hals": [15, 12, 19 + hx, 15 + hy, 2.4, 3.0, 0.55, 1.0]}
	if kind == "konijn":
		return {"kop": [21 + hx, 21.4 + hy, 4.2, 5.2],
			"hals": [15, 13, 19 + hx, 16 + hy, 2.6, 3.2, 0.55, 1.0]}
	if kind == "gans":
		hx = JsGetal.rond(float(p["hx"]) * 2.5)
		hy = JsGetal.rond(float(p["hy"]) * 2.2) if int(p["hy"]) < 0 else int(p["hy"])
		var ky := 21 + hy
		return {"kop": [19 + hx, ky + 5.8, 2.8, 3.0],
			"hals": [14, 13, 19 + hx, ky + 1, 1.9, 2.2, 0.60, 0.9]}
	if kind == "varken":
		return {"kop": [22 + hx, 20 + hy, 4.4, 5.4],
			"hals": [16, 11, 19 + hx, 13 + hy, 3.2, 4.0, 0.45, 1.1]}
	if kind == "beer":
		return {"kop": [22 + hx, 23 + hy, 4.8, 6.0],
			"hals": [16, 13, 20 + hx, 16 + hy, 3.4, 4.2, 0.45, 1.1]}
	if kind == "olifant":
		return {"kop": [22 + hx, 23.2 + hy, 4.8, 5.6],
			"hals": [16, 13, 20 + hx, 16 + hy, 3.4, 4.2, 0.45, 1.1]}
	if kind == "kikker":
		# no neck: the collar lies where the head meets the body; a hat rests on
		# the two eye bulges
		return {"kop": [20.5 + hx, 17.8 + hy, 3.6, 5.6],
			"hals": [12, 8, 20 + hx, 11 + hy, 4.3, 5.4, 0.35, 1.0]}
	if kind == "pinguin":
		var k := _pinguin_kop(p)
		return {"kop": [float(k[0]), float(k[1]) + 4.2, 3.9, 4.5],
			"hals": [12 + int(k[2]), 13, int(k[0]), int(k[1]), 3.3, 4.1, 0.55, 0.9]}
	return {"kop": [22 + hx, 22 + hy, 4.4, 5.6],
		"hals": [16, 12, 20 + hx, 15 + hy, 2.8, 3.6, 0.45, 1.1]}

## A flat brim sunk one layer into the head plus a rounded crown, three layers
## high: a cap, not a box.  Rabbit ears are higher than the crown and stick out.
##
## `til` lifts it and `krimp` narrows brim and crown (the review of 2026-09-24):
## on the goose's small head the HTML's cap sat over the eyes and was wider than
## the head, so a goose in a hat was a hat on a beak.  0 and 0 is the HTML's
## cap exactly (the golden plate `gast_hond_rust_g4_hoedje`).
static func hoedje(v: Array, k: Array, til := 0, krimp := 0.0) -> void:
	var cx: float = k[0]
	var y := JsGetal.vloer(k[1]) + til
	var rx: float = float(k[2]) - krimp
	var rz: float = float(k[3]) - krimp
	ArtVorm.ell(v, cx, y - 0.2, 7.5, rx + 0.7, 0.9, rz + 0.7, HOED, {"e": 3.0})
	var n0 := v.size()
	ArtVorm.ell(v, cx, y, 7.5, rx - 0.8, 3.2, rz - 0.8, HOED, {"e": 3.0, "ymin": y})
	for i in range(n0, v.size()):
		if v[i]["y"] == y + 1:
			v[i]["k"] = HOED_LINT

## A disc across the neck axis — a ring, not a thicker neck.  `dak` holds the
## highest y of the animal per x-column; the collar never rises above it.
static func ring(v: Array, x0: float, y0: float, x1: float, y1: float, cz: float,
		r: float, rz: float, c: Color, tm: float, halfdik: float, dak: Dictionary) -> void:
	var dx := x1 - x0
	var dy := y1 - y0
	var l := sqrt(dx * dx + dy * dy)
	if l == 0.0:
		l = 1.0
	var ta := tm - halfdik / l
	var tb := tm + halfdik / l
	for x in range(JsGetal.vloer(minf(x0, x1) - r), JsGetal.plafond(maxf(x0, x1) + r) + 1):
		if not dak.is_empty() and not dak.has(x):
			continue
		for y in range(JsGetal.vloer(minf(y0, y1) - r), JsGetal.plafond(maxf(y0, y1) + r) + 1):
			if not dak.is_empty() and y > int(dak[x]):
				continue
			var t := ((x - x0) * dx + (y - y0) * dy) / (l * l)
			if t < ta or t > tb:
				continue
			var qx := x0 + dx * t
			var qy := y0 + dy * t
			var d2 := (x - qx) * (x - qx) + (y - qy) * (y - qy)
			if d2 > r * r:
				continue
			var zr := rz * (0.55 + 0.45 * sqrt(1.0 - d2 / (r * r)))
			for z in range(JsGetal.plafond(cz - zr), JsGetal.vloer(cz + zr) + 1):
				v.append({"x": x, "y": y, "z": z, "k": c})

## The same disc, but repainting EXISTING voxels only, so the scarf always runs
## over the outermost face of chin, neck and chest.  `plafond` keeps the paint
## under the neckline: ears laid along the back stay their own colour.
static func ring_verf(v: Array, x0: float, y0: float, x1: float, y1: float, cz: float,
		r: float, rz: float, c: Color, tm: float, halfdik: float, plafond: float) -> void:
	var dx := x1 - x0
	var dy := y1 - y0
	var l := sqrt(dx * dx + dy * dy)
	if l == 0.0:
		l = 1.0
	var ta := tm - halfdik / l
	var tb := tm + halfdik / l
	for p in v:
		if p["y"] > plafond:
			continue
		var t: float = ((p["x"] - x0) * dx + (p["y"] - y0) * dy) / (l * l)
		if t < ta or t > tb:
			continue
		var qx: float = x0 + dx * t
		var qy: float = y0 + dy * t
		var d2: float = (p["x"] - qx) * (p["x"] - qx) + (p["y"] - qy) * (p["y"] - qy)
		if d2 > r * r:
			continue
		var zr := rz * (0.55 + 0.45 * sqrt(1.0 - d2 / (r * r)))
		if absf(p["z"] - cz) <= zr:
			p["k"] = c

## Where does the model stop in a column, on the viewer's side?  The viewer
## sees the +x, +y and +z faces, so the highest z is the skin facing him.
## Returns [z, lowest y, highest y] of the columns x0..x1, or [] for nothing.
static func huid(v: Array, x0: int, x1: int, y0: int, y1: int) -> Array:
	var z := -(1 << 30)
	var ya := 1 << 30
	var yb := -(1 << 30)
	for p in v:
		if p["x"] < x0 or p["x"] > x1 or p["y"] < y0 or p["y"] > y1:
			continue
		z = maxi(z, p["z"])
		ya = mini(ya, p["y"])
		yb = maxi(yb, p["y"])
	return [] if z == -(1 << 30) else [z, ya, yb]

## The same skin in one pass: per column the highest z.  Key = x * 4096 + y.
static func huid_kaart(v: Array) -> Dictionary:
	var m := {}
	for p in v:
		var k: int = int(p["x"]) * 4096 + int(p["y"])
		if not m.has(k) or p["z"] > m[k]:
			m[k] = p["z"]
	return m

## The lowest point ON SCREEN of the voxels v[van..tot) — the same formula the
## bake uses, so it shows whether something hangs out under the animal.
static func py_max(v: Array, van: int, tot: int) -> float:
	var m := -1e9
	for i in range(van, tot):
		var p: Dictionary = v[i]
		var q: float = (p["x"] + p["z"]) * (ArtVorm.S / 2.0) - (p["y"] + 1) * ArtVorm.HG
		if q > m:
			m = q
	return m

## Per x-column the highest y of the model: the roof the collar stays under.
static func dak_van(v: Array) -> Dictionary:
	var m := {}
	for p in v:
		var x: int = p["x"]
		if not m.has(x) or p["y"] > m[x]:
			m[x] = p["y"]
	return m

## A thick collar around the neck plus a slip hanging over the chest toward the
## viewer, with a white fringe at the bottom.
##
## `o` sizes and colours it; empty is the HTML's scarf exactly (the golden
## plate `gast_hond_rust_g4_sjaaltje`):
##   kl, fr      the cloth and the fringe (SJAAL, SJAAL_FR)
##   streep      a second colour in diagonal stripes (none)
##   band        half the width of the painted band along the neck (1.8)
##   ring, ringdik  how far the collar stands off the neck, and its width (1.2, 2.2)
##   slip, breed    how many layers the slip hangs down, and its width (7, 4)
## `sjaal_maat(kind)` gives the smaller animals a smaller scarf (review of
## 2026-09-24): on the goose the HTML's scarf coloured the whole neck from the
## body up to the beak, and on the cat and the rabbit its slip covered the
## chest.
static func sjaaltje(v: Array, h: Array, o: Dictionary = {}) -> void:
	var kl: Color = o.get("kl", SJAAL)
	var fr: Color = o.get("fr", SJAAL_FR)
	var band: float = o.get("band", 1.8)
	var uit: float = o.get("ring", 1.2)
	var ringdik: float = o.get("ringdik", 2.2)
	var slip: int = o.get("slip", 7)
	var breed: int = o.get("breed", 4)
	var tm: float = h[6]
	var dik: float = h[7]
	var r: float = float(h[4]) + dik
	var rz: float = float(h[5]) + dik
	var x0: float = h[0]
	var y0: float = h[1]
	var x1: float = h[2]
	var y1: float = h[3]
	var dak := dak_van(v)
	var sy := JsGetal.rond(y0)
	var plafond := float(JsGetal.rond(maxf(y0, y1)))
	for x in dak.keys():
		if dak[x] > plafond:
			dak[x] = plafond
	ring_verf(v, x0, y0, x1, y1, 7.5, r + band, rz + band, kl, tm, band, plafond)
	ring(v, x0, y0, x1, y1, 7.5, r + uit, rz + uit, kl, tm, ringdik, dak)
	# First measure every place, then put them down: otherwise layer 2 measures
	# the slip of layer 1.
	var kaart := huid_kaart(v)
	var lagen: Array = []
	var basis := JsGetal.rond(x0)
	for y in slip:
		var yy := sy - y
		var xm := basis + 2
		while xm > basis - 3:
			if kaart.has(xm * 4096 + yy):
				break
			xm -= 1
		for i in breed:
			var k := (xm - i) * 4096 + yy
			if kaart.has(k):
				lagen.append([xm - i, yy, int(kaart[k]) + 1, fr if y == slip - 1 else kl])
	for l in lagen:
		ArtVorm.bx(v, l[0], l[1], l[2], 1, 1, 2, l[3])
	if o.has("streep"):
		# diagonal stripes over everything the scarf painted or added — the
		# animal's own colours never equal the cloth, so only the scarf changes
		var streep: Color = o["streep"]
		for p in v:
			if p["k"] == kl and (int(p["x"]) + int(p["y"])) % 3 == 0:
				p["k"] = streep

## The scarf's size per species (see `sjaaltje`); the dog keeps the HTML's.
static func sjaal_maat(kind: String) -> Dictionary:
	match kind:
		"gans":
			return {"band": 0.9, "ring": 0.5, "ringdik": 1.0, "slip": 3, "breed": 2}
		"poes", "konijn":
			return {"band": 1.4, "ring": 0.9, "ringdik": 1.6, "slip": 4, "breed": 3}
		"kikker":
			return {"band": 1.2, "ring": 0.8, "ringdik": 1.4, "slip": 3, "breed": 3}
		"pinguin":
			return {"band": 1.1, "ring": 0.8, "ringdik": 1.2, "slip": 4, "breed": 3}
	return {}

## A ball with a white equator against the chest, fixed to the SKIN of the
## already-posed model, so it stays a round ball even lying in bed.
static func bal(v: Array, h: Array, kl: Color = BAL_KL, band: Color = BAL_BAND) -> void:
	var sx := JsGetal.rond(h[0])
	var k := huid(v, sx - 2, sx, -(1 << 30), 1 << 30)
	if k.is_empty():
		return
	var r := 2.7
	var cy := JsGetal.rond(k[1] + (k[2] - k[1]) * 0.45)
	var n0 := v.size()
	var onder := py_max(v, 0, n0)
	ArtVorm.ell(v, sx + 1.5, cy, k[0] + 1.4, r, r, r, kl, {"e": 2.2})
	# The ball may not sink below the animal: lying down it would stick out
	# exactly in the strip where a bed passes.
	var zak := JsGetal.plafond((py_max(v, n0, v.size()) - onder + 1) / float(ArtVorm.HG))
	if zak > 0:
		for i in range(n0, v.size()):
			v[i]["y"] = int(v[i]["y"]) + zak
		cy += zak
	for i in range(n0, v.size()):
		if v[i]["y"] == cy:
			v[i]["k"] = band

# ----------------------------------------------------------- de garderobe

## The lowest layer a hat may use: the one over the top of the eyes (the rows
## `ogen()` paints in each model), so a hat never covers the face.
static func _kop_vrij(kind: String, p: Dictionary) -> int:
	var hy: int = p["hy"]
	match kind:
		"poes":
			return 19 + hy
		"konijn":
			return 20 + hy
		"gans":
			var ghy: int = JsGetal.rond(float(p["hy"]) * 2.2) if int(p["hy"]) < 0 else int(p["hy"])
			return 21 + ghy + 5
		"varken":
			return 19 + hy
		"beer", "olifant":
			return 21 + hy
		"kikker":
			return 17 + hy
		"pinguin":
			return int(_pinguin_kop(p)[1]) + 3
	return 20 + hy

## Where the eyes of this species sit in this pose — the numbers of its
## `ogen()` call: [x, y, rows, width, z of the left eye, z of the right eye].
static func _ogen_van(kind: String, p: Dictionary) -> Array:
	var hx: int = p["hx"]
	var hy: int = p["hy"]
	match kind:
		"poes":
			return [24 + hx, 17 + hy, 2, 2, 4, 11]
		"konijn":
			return [24 + hx, 18 + hy, 2, 2, 4, 11]
		"gans":
			var ghx := JsGetal.rond(float(p["hx"]) * 2.5)
			var ghy: int = JsGetal.rond(float(p["hy"]) * 2.2) if int(p["hy"]) < 0 else int(p["hy"])
			return [20 + ghx, 21 + ghy + 4, 1, 1, 5, 10]
		"varken":
			return [25 + hx, 17 + hy, 2, 2, 4, 11]
		"beer", "olifant":
			return [25 + hx, 19 + hy, 2, 2, 4, 11]
		"kikker":
			return [22 + hx, 15 + hy, 2, 2, 3, 12]
		"pinguin":
			var k := _pinguin_kop(p)
			return [int(k[0]) + 2, int(k[1]) + 1, 2, 1, 5, 10]
	return [25 + hx, 18 + hy, 2, 2, 4, 11]

## A cap: a low dome on the head, a flat peak over the face and a button on
## top.  Three layers, and the peak stays over the eyes, not on them.
static func pet(v: Array, k: Array, y0: int) -> void:
	var cx := float(k[0]) - 0.4
	var rx := maxf(1.6, float(k[2]) - 0.7)
	var rz := maxf(1.8, float(k[3]) - 0.8)
	ArtVorm.ell(v, cx, y0, 7.5, rx, 2.4, rz, PET_KL, {"e": 2.6, "ymin": y0})
	ArtVorm.ell(v, cx + rx + 0.6, y0, 7.5, 1.9, 0.5, maxf(1.2, rz - 1.0), PET_KLEP, {"e": 2.4})
	ArtVorm.bx(v, JsGetal.rond(cx), y0 + 3, 7, 1, 1, 2, WIT)

## A straw hat: a brim one layer thick, a little wider than the head, and a
## low crown with a pink ribbon round it.
static func strohoed(v: Array, k: Array, y0: int) -> void:
	var cx: float = k[0]
	var rx: float = k[2]
	var rz: float = k[3]
	ArtVorm.ell(v, cx, y0, 7.5, rx * 1.18, 0.5, rz * 1.12, STRO, {"e": 2.6})
	var n0 := v.size()
	ArtVorm.ell(v, cx, y0 + 1, 7.5, maxf(1.4, rx - 1.4), 1.9, maxf(1.6, rz - 1.4), STRO,
		{"e": 3.0, "ymin": y0 + 1})
	for i in range(n0, v.size()):
		if int(v[i]["y"]) == y0 + 1:
			v[i]["k"] = STRO_LINT

## A bow on top of the head: a knot in the middle and a loop to each side that
## rises outward.  In front of the cat's and the rabbit's ears, not in them.
static func strik(v: Array, k: Array, y0: int) -> void:
	var x := JsGetal.rond(float(k[0]))
	var lus := 2 if float(k[3]) < 4.0 else 3
	ArtVorm.bx(v, x, y0, 7, 2, 2, 2, STRIK_KNOOP)
	for i in lus:
		var h := 2 if i == 0 else 3
		ArtVorm.bx(v, x, y0, 6 - i, 2, h, 1, STRIK_KL)
		ArtVorm.bx(v, x, y0, 9 + i, 2, h, 1, STRIK_KL)

## A little crown: a gold ring on the head with every other cell a point, and
## a ruby at the front.  Smaller than the head, so the ears stay out of it.
static func kroon(v: Array, k: Array, y0: int, kl: Color = GOUD, kl_d: Color = GOUD_D,
		steen: Color = ROBIJN) -> void:
	var cx: float = k[0]
	var r := maxf(1.5, minf(float(k[2]), float(k[3])) - 1.5)
	var voor := Vector2i(-(1 << 20), 0)
	for x in range(JsGetal.vloer(cx - r - 1.0), JsGetal.plafond(cx + r + 1.0) + 1):
		for z in range(JsGetal.vloer(7.5 - r - 1.0), JsGetal.plafond(7.5 + r + 1.0) + 1):
			var d := Vector2(float(x) - cx, float(z) - 7.5).length()
			if d > r + 0.5 or d < r - 0.8:
				continue
			v.append({"x": x, "y": y0, "z": z, "k": kl_d})
			v.append({"x": x, "y": y0 + 1, "z": z, "k": kl})
			if (x + z) % 2 == 0:
				v.append({"x": x, "y": y0 + 2, "z": z, "k": kl})
			if x > voor.x or (x == voor.x and absf(float(z) - 7.5) < absf(float(voor.y) - 7.5)):
				voor = Vector2i(x, z)
	if voor.x > -(1 << 20):
		v.append({"x": voor.x, "y": y0 + 1, "z": voor.y, "k": steen})

## A tie: a knot at the throat and a blade down the chest, one voxel in front
## of the skin all the way, so it follows the animal's own shape.  Only skin
## under the neck's front edge counts — the chin and the muzzle stick out
## further and the tie must not float in front of them.
static func das(v: Array, h: Array) -> void:
	var grens := float(h[0]) + float(h[4]) + 1.5
	var voor := {}
	for p in v:
		if float(p["x"]) > grens:
			continue
		var key := int(p["y"]) * 64 + int(p["z"])
		if not voor.has(key) or int(p["x"]) > int(voor[key]):
			voor[key] = int(p["x"])
	# under the head: the throat itself hides behind the chin from where the
	# camera looks, so the knot sits on the chest just below it
	var top := JsGetal.rond(float(h[1])) - 2
	for i in 5:
		var y := top - i
		for z in [7, 8]:
			var key: int = y * 64 + int(z)
			if voor.has(key):
				v.append({"x": int(voor[key]) + 1, "y": y, "z": z,
					"k": DAS_KNOOP if i == 0 or i == 4 else DAS_KL})

## A string of pearls round the neck where it leaves the body — where the
## dog wears its collar, the one stretch of neck the head and the ears do not
## hide — a thin ring just off the skin, pearls alternating with gold beads,
## so it shows on the white goose as well as on the sand-coloured dog.
static func parels(v: Array, h: Array, kl: Color = PAREL, kraal: Color = GOUD) -> void:
	var dak := dak_van(v)
	var n0 := v.size()
	ring(v, h[0], h[1], h[2], h[3], 7.5, float(h[4]) + float(h[7]) * 0.8,
		float(h[5]) + float(h[7]) * 0.8, kl, 0.12, 0.7, dak)
	for i in range(n0, v.size()):
		if (int(v[i]["x"]) + int(v[i]["y"]) + int(v[i]["z"])) % 2 == 1:
			v[i]["k"] = kraal

## Shoes only repaint the paws — nothing is added, so the animal keeps its
## shape.  Measured from the bottom of every column, so a lifted paw in the
## walk wears its shoe too; columns that do not reach the floor (the body,
## the tail) are never touched.
static func schoenen(v: Array, naam: String, kind: String) -> void:
	var hoog := 1 if naam in ["gympjes", "slofjes", "zwemvliezen", "pantoffels", "rolschaatsen"] else 3
	if kind in ["konijn", "kikker", "pinguin"]:
		hoog = 1                     # its (hind) feet sit under the haunch or the belly
	var bodem := {}
	for p in v:
		var key := int(p["x"]) * 4096 + int(p["z"])
		if not bodem.has(key) or int(p["y"]) < int(bodem[key]):
			bodem[key] = int(p["y"])
	for p in v:
		var b := int(bodem[int(p["x"]) * 4096 + int(p["z"])])
		var y := int(p["y"]) - b
		if b > 1 or y > hoog or int(p["y"]) > 4:
			continue
		match naam:
			"gympjes":
				p["k"] = WIT if y == 0 and kind != "gans" else GYMP
			"slofjes":
				p["k"] = GOUD_D if y == 0 else GOUD
			"laarsjes":
				p["k"] = LAARS_RAND if y == hoog else LAARS
			"zwemvliezen":
				p["k"] = ZWEMVLIES
			"pantoffels":
				p["k"] = PANTOFFEL if y == 0 else PANTOFFEL_L
			"regenlaarsjes":
				p["k"] = REGEN_RAND if y == hoog else REGEN
			"rolschaatsen":
				# a boot on a row of wheels
				if y == 0:
					p["k"] = ROL_WIEL if (int(p["x"]) + int(p["z"])) % 2 == 0 else WIT
				else:
					p["k"] = ROL
			_:
				p["k"] = SOK if y % 2 == 0 else WIT

## Sunglasses: a dark lens over each eye, a rim over and beside it, and a
## bridge over the nose — one voxel in front of the face, the eyes' own size.
static func zonnebril(v: Array, kind: String, p: Dictionary, montuur: Color = MONTUUR,
		glas: Color = GLAS) -> void:
	var e := _ogen_van(kind, p)
	var ex: int = e[0]
	var ey: int = e[1]
	var eh: int = e[2]
	var ew: int = e[3]
	var z1: int = e[4]
	var z2: int = e[5]
	var voor := {}
	for q in v:
		var y := int(q["y"])
		if int(q["x"]) < ex - 1 or y < ey or y > ey + eh:
			continue
		var key := y * 64 + int(q["z"])
		if not voor.has(key) or int(q["x"]) > int(voor[key]):
			voor[key] = int(q["x"])
	var cellen: Array = []
	for zs in [[z1, z1 + ew - 1], [z2 - ew + 1, z2]]:
		for y in range(ey, ey + eh + 1):
			for z in range(int(zs[0]) - 1, int(zs[1]) + 2):
				var rand: bool = y == ey + eh or z == int(zs[0]) - 1 or z == int(zs[1]) + 1
				cellen.append([y, z, montuur if rand else glas])
	for z in range(z1 + ew + 1, z2 - ew):
		cellen.append([ey + eh, z, montuur])
	for c in cellen:
		var key: int = int(c[0]) * 64 + int(c[1])
		if voor.has(key):
			v.append({"x": int(voor[key]) + 1, "y": c[0], "z": c[1], "k": c[2]})

## Little bells (2026-10-07): the pearls' ring in gold with red beads, and a
## gold bell hanging from its front under the chin — on the dog the ears hide
## the ring itself, the bell still shows.
static func belletjes(v: Array, h: Array) -> void:
	var n0 := v.size()
	parels(v, h, GOUD, ROBIJN)
	var voor := {}
	for i in range(n0, v.size()):
		var p: Dictionary = v[i]
		if voor.is_empty() or int(p["x"]) > int(voor["x"]) \
				or (int(p["x"]) == int(voor["x"]) and int(p["z"]) > int(voor["z"])) \
				or (int(p["x"]) == int(voor["x"]) and int(p["z"]) == int(voor["z"])
					and int(p["y"]) < int(voor["y"])):
			voor = p
	if voor.is_empty():
		return
	var x := int(voor["x"])
	var y := int(voor["y"])
	var z := int(voor["z"])
	v.append({"x": x, "y": y - 1, "z": z, "k": GOUD})
	v.append({"x": x, "y": y - 1, "z": z - 1, "k": GOUD})
	v.append({"x": x, "y": y - 2, "z": z, "k": GOUD_D})

## A medal (2026-12-28, the adventure): the pearls' ring as a red and white
## ribbon, and a gold medal of two by two hanging from its front on the chest.
static func medaille(v: Array, h: Array) -> void:
	var n0 := v.size()
	parels(v, h, LINT, WIT)
	var voor := {}
	for i in range(n0, v.size()):
		var p: Dictionary = v[i]
		if voor.is_empty() or int(p["x"]) > int(voor["x"]) \
				or (int(p["x"]) == int(voor["x"]) and int(p["z"]) > int(voor["z"])) \
				or (int(p["x"]) == int(voor["x"]) and int(p["z"]) == int(voor["z"])
					and int(p["y"]) < int(voor["y"])):
			voor = p
	if voor.is_empty():
		return
	var x := int(voor["x"])
	var y := int(voor["y"])
	var z := int(voor["z"])
	v.append({"x": x, "y": y - 1, "z": z, "k": GOUD})
	v.append({"x": x, "y": y - 1, "z": z - 1, "k": GOUD})
	v.append({"x": x, "y": y - 2, "z": z, "k": GOUD_D})
	v.append({"x": x, "y": y - 2, "z": z - 1, "k": GOUD})

## A party hat (2026-10-07): two narrowing discs, pink then white, and a gold
## pompon on top — three layers, smaller than the head, so the ears stay out.
static func feestmuts(v: Array, k: Array, y0: int) -> void:
	var cx: float = k[0]
	var r := maxf(1.4, minf(float(k[2]), float(k[3])) - 1.6)
	ArtVorm.ell(v, cx, y0, 7.5, r, 0.6, r, FEEST, {"e": 2.6})
	ArtVorm.ell(v, cx, y0 + 1, 7.5, maxf(0.9, r - 0.9), 0.6, maxf(0.9, r - 0.9), WIT, {"e": 2.6})
	ArtVorm.bx(v, JsGetal.rond(cx), y0 + 2, 7, 1, 1, 2, GOUD)

## A flower on the head (2026-10-07): a yellow heart with four pink petals, one
## layer, in the middle of the crown.
static func bloem(v: Array, k: Array, y0: int) -> void:
	var x := JsGetal.rond(float(k[0]))
	ArtVorm.bx(v, x, y0, 7, 1, 1, 2, GOUD)
	ArtVorm.bx(v, x - 1, y0, 7, 1, 1, 2, FEEST)
	ArtVorm.bx(v, x + 1, y0, 7, 1, 1, 2, FEEST)
	ArtVorm.bx(v, x, y0, 6, 1, 1, 1, FEEST)
	ArtVorm.bx(v, x, y0, 9, 1, 1, 1, FEEST)

# ------------------------------------------------- de kleren van 2026-12-28

const LIJF_NAMEN := ["trui", "jurkje", "regenjas", "zwemband", "tuinbroek", "schort", "pyjama",
	"ruimtepak"]
const RUG_NAMEN := ["rugzak", "cape", "vleugeltjes", "duikfles"]

## The trunk of every kind: the numbers of its body ellipsoid in the model
## function above — [cx, cy, rx, ry, rz, roundness, flat bottom] at z 7.5.
## Clothes repaint exactly these cells, so a garment never colours a head, a
## tail, an ear or a wing (`tests/test_art.gd` holds every cell against the
## model).
const ROMP := {
	"hond": [10.5, 9.5, 7.0, 4.4, 5.8, 3.4, 5],
	"poes": [10.5, 10.5, 6.4, 4.2, 5.0, 3.2, 6],
	"konijn": [11.0, 10.0, 6.2, 5.0, 5.2, 3.2, 5],
	"gans": [10.0, 10.5, 6.2, 4.6, 5.2, 3.0, 5],
	"vos": [10.5, 9.5, 6.8, 4.0, 5.4, 3.4, 5],
	"varken": [11.0, 9.0, 7.6, 5.2, 6.4, 3.2, 4],
	"beer": [11.0, 10.0, 7.4, 5.2, 6.4, 3.2, 5],
	"kikker": [11.0, 7.0, 7.0, 5.0, 6.0, 2.8, 2],
	"pinguin": [11.0, 9.5, 4.6, 8.5, 5.6, 2.6, 2],
	"olifant": [11.0, 10.5, 7.6, 5.4, 6.4, 3.2, 5],
}

## The trunk of `kind` in pose `p`, for the clothes:
##   cel     {Vector3i: [a, buik]} — every cell of the trunk as it stands in the
##           model, with its place `a` along the body (x on four legs; the
##           height on the upright penguin) and whether it is on the belly side
##           (the lower half; the penguin's front)
##   a0, a1  the first and the last place along the body
##   staand  upright (the penguin); lean = its bow
##   cx, cy, rx, ry, rz, ymin   the ellipsoid
static func romp(kind: String, p: Dictionary) -> Dictionary:
	var r: Array = ROMP.get(kind, ROMP["hond"])
	var t: Array = []
	ArtVorm.ell(t, r[0], r[1], 7.5, r[2], r[3], r[4], WIT, {"e": r[5], "ymin": r[6]})
	var staand := kind == "pinguin"
	var lean := int(_pinguin_kop(p)[2]) if staand else 0
	var cel := {}
	var a0 := 1 << 30
	var a1 := -(1 << 30)
	for q in t:
		var x := int(q["x"])
		var y := int(q["y"])
		var a := y if staand else x
		a0 = mini(a0, a)
		a1 = maxi(a1, a)
		var buik: bool = (float(x) >= float(r[0])) if staand else (float(y) <= float(r[1]))
		if lean > 0:
			x += JsGetal.rond(lean * float(y) / 18.0)
		cel[Vector3i(x, y, int(q["z"]))] = [a, buik]
	return {"cel": cel, "a0": a0, "a1": a1, "staand": staand, "lean": lean,
		"cx": float(r[0]), "cy": float(r[1]), "rx": float(r[2]), "ry": float(r[3]),
		"rz": float(r[4]), "ymin": int(r[6])}

## A disc round the body at place `a` (± `half`), `uit` voxels off the widest
## skin — a skirt, a swim ring.  Only the cells outside the animal are added,
## and nothing lower than `laag`.  Returns the index of the first voxel added.
static func _om_het_lijf(v: Array, R: Dictionary, a: float, half: float, uit: float,
		kl: Color, laag: int) -> int:
	var n0 := v.size()
	var t: Array = []
	var bezet := {}
	for q in v:
		bezet[Vector3i(int(q["x"]), int(q["y"]), int(q["z"]))] = true
	if bool(R["staand"]):
		var cx: float = R["cx"]
		ring(t, cx, a - 1.0, cx, a + 1.0, 7.5, float(R["rx"]) + uit, float(R["rz"]) + uit,
			kl, 0.5, half, {})
		var lean := int(R["lean"])
		for q in t:
			q["x"] = int(q["x"]) + JsGetal.rond(lean * float(q["y"]) / 18.0)
	else:
		var cy: float = R["cy"]
		ring(t, a - 1.0, cy, a + 1.0, cy, 7.5, float(R["ry"]) + uit, float(R["rz"]) + uit,
			kl, 0.5, half, {})
	for q in t:
		var key := Vector3i(int(q["x"]), int(q["y"]), int(q["z"]))
		if bezet.has(key) or int(q["y"]) < laag:
			continue
		bezet[key] = true
		v.append(q)
	return n0

## CLOTHES (slot `lijf`): the trunk repainted from the haunch to the neck — on
## the upright penguin from the hip to the shoulder — in the piece's cloth and
## pattern, the tops of the legs as sleeves or trouser legs where the piece has
## them, and for a few a frill off the skin.  The animal keeps its shape, its
## head, its tail and its paws: it stays the animal it is.
static func lijf(v: Array, kind: String, p: Dictionary, naam: String) -> void:
	var R := romp(kind, p)
	var cel: Dictionary = R["cel"]
	var staand: bool = R["staand"]
	var a0: int = R["a0"]
	var a1: int = R["a1"]
	# where the cloth begins (the haunch, the hip) and ends (the neck)
	var van := a0 + (3 if staand else 2)
	var tot := a1 - (3 if staand else 0)
	if naam == "regenjas" or naam == "ruimtepak":
		van -= 1
	var n := tot - van
	var m := n / 2
	var rcx: float = R["cx"]
	var rcy: float = R["cy"]
	if naam == "zwemband":
		var b0 := _om_het_lijf(v, R, float(van + m) + 0.5, 1.3, 2.3, BAND_ROOD, 1)
		for i in range(b0, v.size()):
			var q: Dictionary = v[i]
			var hoek := atan2(float(q["x"]) - rcx, float(q["z"]) - 7.5) if staand \
				else atan2(float(q["y"]) - rcy, float(q["z"]) - 7.5)
			if int(floor((hoek + PI) / (TAU / 8.0) + 0.5)) % 2 == 0:
				q["k"] = WIT
		return
	for q in v:
		var key := Vector3i(int(q["x"]), int(q["y"]), int(q["z"]))
		if not cel.has(key):
			continue
		var a: int = cel[key][0]
		if a < van or a > tot:
			continue
		var buik: bool = cel[key][1]
		var i := a - van
		var x := int(q["x"])
		var y := int(q["y"])
		var z := int(q["z"])
		# the two straps of a bib: over the shoulders
		var band: bool = z == 4 or z == 5 or z == 10 or z == 11
		match naam:
			"trui":
				q["k"] = TRUI
				if i == 0 or i == n:
					q["k"] = TRUI_RAND
				elif i == m or (absi(i - m) == 1 and (x + y + z) % 2 == 0):
					q["k"] = TRUI_RAND
			"regenjas":
				q["k"] = REGENJAS_D if i == 0 or i == n else REGENJAS
			"jurkje":
				q["k"] = JURK
				if i == n:
					q["k"] = WIT
				elif (x * 2 + y * 3 + z) % 7 == 0:
					q["k"] = WIT
			"tuinbroek":
				if i <= m + 1:
					q["k"] = DENIM_D if i == 0 else DENIM
				elif buik and (not staand or absf(float(z) - 7.5) <= 3.0):
					q["k"] = DENIM
				elif band and i < n:
					q["k"] = DENIM_D
			"schort":
				if staand:
					if buik and i >= 1 and i <= n - 2:
						q["k"] = WIT if (x + y + z) % 2 == 0 else SCHORT_B
					elif i == m + 2 or (band and buik and i > n - 2):
						q["k"] = SCHORT_BAND
				elif i >= n - 6 and float(y) <= rcy + 2.0:
					q["k"] = WIT if (x + y + z) % 2 == 0 else SCHORT_B
				elif i == n - 7 or i == n - 8 or (i >= n - 6 and band):
					q["k"] = SCHORT_BAND
			"pyjama":
				q["k"] = WIT if i == n or i % 3 == 1 else PYJ
			"ruimtepak":
				q["k"] = RUIMTE_O if i == n else RUIMTE
	# sleeves and trouser legs: the tops of the legs under the trunk
	var rijen := {"trui": 2, "regenjas": 2, "tuinbroek": 3, "pyjama": 3, "ruimtepak": 3}
	var hoog := int(rijen.get(naam, 0))
	if hoog > 0 and not staand and kind != "kikker":
		var ymin := int(R["ymin"])
		for q in v:
			var y := int(q["y"])
			var x := int(q["x"])
			if y >= ymin or y < ymin - hoog or x < van - 2 or x > a1 + 3:
				continue
			var voor: bool = float(x) > rcx + 0.5
			var zoom: bool = y == ymin - hoog
			match naam:
				"trui":
					if voor:
						q["k"] = TRUI_RAND if zoom else TRUI
				"regenjas":
					q["k"] = REGENJAS_D if zoom else REGENJAS
				"tuinbroek":
					if not voor:
						q["k"] = DENIM_D if zoom else DENIM
				"pyjama":
					q["k"] = WIT if zoom else PYJ
				"ruimtepak":
					q["k"] = RUIMTE_O if zoom else RUIMTE
	if naam == "jurkje":
		# the skirt: two frills round the hips, the lower one wider, a white hem
		var laag := 1 if staand else int(R["ymin"]) - 2
		var s0 := _om_het_lijf(v, R, float(van) + 0.5, 0.9, 1.9 if staand else 2.4, WIT, laag)
		_om_het_lijf(v, R, float(van) + 2.5, 0.7 if staand else 1.2, 1.2 if staand else 1.4, JURK_ROK, laag)
		for i in range(s0, v.size()):
			var q: Dictionary = v[i]
			var a := int(q["y"]) if staand else int(q["x"])
			if a > van:
				q["k"] = JURK_ROK
	elif naam == "ruimtepak":
		_ruimtepak(v, kind, p, R, van, tot)
	elif naam == "regenjas":
		# the hood, folded on the nape
		var h: Array = ankers(kind, p)["hals"]
		var hx0 := JsGetal.rond(float(h[0]) + (float(h[2]) - float(h[0])) * 0.3)
		var hy0 := JsGetal.rond(float(h[1]) + (float(h[3]) - float(h[1])) * 0.3)
		var toppen := {}
		for q in v:
			var x := int(q["x"])
			var z := int(q["z"])
			if x < hx0 - 2 or x > hx0 or z < 5 or z > 10:
				continue
			var kz := Vector2i(x, z)
			if int(q["y"]) <= hy0 + 5 and (not toppen.has(kz) or int(q["y"]) > int(toppen[kz])):
				toppen[kz] = int(q["y"])
		for kz in toppen:
			v.append({"x": kz.x, "y": int(toppen[kz]) + 1, "z": kz.y,
				"k": REGENJAS_D if kz.x == hx0 - 2 else REGENJAS})
			if kz.x == hx0 - 1:
				v.append({"x": kz.x, "y": int(toppen[kz]) + 2, "z": kz.y, "k": REGENJAS})

## What makes the white suit a SPACE suit (de raketbasis): the fat orange ring
## at the neck where the helmet clicks on, a narrow belt, and a blue box with
## coloured buttons at the side — on the upright penguin in front.
static func _ruimtepak(v: Array, kind: String, p: Dictionary, R: Dictionary, van: int, tot: int) -> void:
	var staand: bool = R["staand"]
	var n := tot - van
	# (the frog and the penguin are too short for a belt AND a ring: white wins)
	if not staand and kind != "kikker":
		_om_het_lijf(v, R, float(van) + 2.0, 0.6, 1.0, RUIMTE_O, int(R["ymin"]) - 1)
	var h: Array = ankers(kind, p)["hals"]
	var t: Array = []
	ring(t, h[0], h[1], h[2], h[3], 7.5, float(h[4]) + 2.1, float(h[5]) + 2.1, RUIMTE_O, 0.12, 0.9, {})
	_erbij(v, t, 1)
	# the box, flat on the widest skin at the viewer's side, so it is a box and
	# does not follow every step of the belly
	var a0 := (10 if staand else van + n / 2)
	var b0 := (5 if staand else JsGetal.rond(R["cy"]) - 2)
	var vlak := -99
	if staand:
		# his belly alone: bowing, his beak is in front of it
		for c in R["cel"]:
			if c.y >= a0 - 3 and c.y <= a0 and c.z >= b0 and c.z < b0 + 6:
				vlak = maxi(vlak, c.x)
	else:
		for q in v:
			var x := int(q["x"])
			var y := int(q["y"])
			if x >= a0 and x < a0 + 5 and y >= b0 and y < b0 + 4:
				vlak = maxi(vlak, int(q["z"]))
	if vlak < 0:
		return
	var doos: Array = []
	for i in 5:
		for j in 4:
			var kl := RUIMTE_P
			if j == 1 or j == 2:
				kl = [RUIMTE_P, KNOP_A, RUIMTE_P, KNOP_B, RUIMTE_P][i]
			if staand:
				doos.append({"x": vlak + 1, "y": a0 - 3 + j, "z": 10 - i, "k": kl})
			else:
				doos.append({"x": a0 + i, "y": b0 + j, "z": vlak + 1, "k": kl})
	_erbij(v, doos)

## ON THE BACK (slot `rug`): a backpack, a cape or a pair of wings.  On four
## legs it lies on the back behind the neck; on the upright penguin it hangs
## behind it and shows beside and over the shoulders.
static func rug(v: Array, kind: String, p: Dictionary, naam: String) -> void:
	var R := romp(kind, p)
	var cel: Dictionary = R["cel"]
	var staand: bool = R["staand"]
	var lean := int(R["lean"])
	var cx: float = R["cx"]
	var cy: float = R["cy"]
	var bezet := {}
	# per column of the trunk its top, per row its sides and (upright) its back
	var top := {}
	var achter := {}
	var zmax := {}
	var zmin := {}
	for key in cel:
		var c: Vector3i = key
		var kz := Vector2i(c.x, c.z)
		if not top.has(kz) or c.y > int(top[kz]):
			top[kz] = c.y
		var yz := Vector2i(c.y, c.z)
		if not achter.has(yz) or c.x < int(achter[yz]):
			achter[yz] = c.x
		var xy := Vector2i(c.x, c.y)
		if not zmax.has(xy) or c.z > int(zmax[xy]):
			zmax[xy] = c.z
		if not zmin.has(xy) or c.z < int(zmin[xy]):
			zmin[xy] = c.z
	for q in v:
		bezet[Vector3i(int(q["x"]), int(q["y"]), int(q["z"]))] = true
	var erbij: Array = []
	var mx := JsGetal.rond(cx)
	var ytop := JsGetal.vloer(cy + float(R["ry"]))
	var xrug := JsGetal.rond(cx - float(R["rx"]))
	match naam:
		"rugzak":
			if staand:
				for y in range(8, 15):
					var s := JsGetal.rond(lean * float(y) / 18.0)
					for x in range(xrug - 3 + s, xrug + 2 + s):
						for z in range(5, 11):
							var zak: bool = x == xrug - 3 + s and y < 12 and z > 5 and z < 10
							erbij.append({"x": x, "y": y, "z": z, "k": RUGZAK_L if y == 14
								else (RUGZAK_ZAK if zak else RUGZAK)})
				# the straps over the shoulders
				for q in v:
					var c := Vector3i(int(q["x"]), int(q["y"]), int(q["z"]))
					if cel.has(c) and (c.z == 4 or c.z == 11) and c.y >= 9:
						q["k"] = RUGZAK_D
			else:
				for x in range(mx - 1, mx + 3):
					for z in range(5, 11):
						for y in range(ytop - 1, ytop + 4):
							var zak: bool = z == 10 and y >= ytop + 1 and y <= ytop + 2 and x > mx - 1 and x < mx + 2
							erbij.append({"x": x, "y": y, "z": z, "k": RUGZAK_L if y == ytop + 3
								else (RUGZAK_ZAK if zak else RUGZAK)})
				# the strap round the belly
				for q in v:
					var c := Vector3i(int(q["x"]), int(q["y"]), int(q["z"]))
					if cel.has(c) and c.x == mx + 1:
						q["k"] = RUGZAK_D
		"cape":
			if staand:
				for yz in achter:
					var y: int = yz.x
					if y < 4 or y > 15:
						continue
					var s := JsGetal.rond(lean * float(y) / 18.0)
					erbij.append({"x": int(achter[yz]) + s - 1, "y": y, "z": yz.y,
						"k": CAPE_D if y == 4 else CAPE})
				# wider than the back, and wider still at the hem: it shows on both
				# sides of him
				for y in range(3, 16):
					var s := JsGetal.rond(lean * float(y) / 18.0)
					var half := 5.6 + float(15 - y) * 0.2
					for z in range(JsGetal.plafond(7.5 - half), JsGetal.vloer(7.5 + half) + 1):
						erbij.append({"x": xrug - 1 + s, "y": y, "z": z, "k": CAPE_D if y == 3 else CAPE})
				# tied under the chin: a red collar with a gold clasp
				for q in v:
					var c := Vector3i(int(q["x"]), int(q["y"]), int(q["z"]))
					if cel.has(c) and c.y == 15:
						q["k"] = GOUD if (c.z == 7 or c.z == 8) and bool(cel[c][1]) else CAPE
			else:
				var a0: int = R["a0"]
				var a1: int = R["a1"]
				for kz in top:
					var x: int = kz.x
					var z: int = kz.y
					var y := int(top[kz])
					if x < a0 + 1 or float(y) < cy + 1.0:
						continue
					erbij.append({"x": x, "y": y + 1, "z": z,
						"k": GOUD if x == a1 and (z == 7 or z == 8) else CAPE})
				# and it hangs down behind
				var zoom := JsGetal.rond(cy) - 3
				for z in range(4, 12):
					for y in range(zoom, ytop + 1):
						erbij.append({"x": a0, "y": y, "z": z, "k": CAPE_D if y == zoom else CAPE})
						erbij.append({"x": a0 - 1, "y": y, "z": z, "k": CAPE_D if y == zoom else CAPE})
		"duikfles":
			duikfles(v, R)
			# its two straps round the belly, as the backpack has one
			for q in v:
				var c := Vector3i(int(q["x"]), int(q["y"]), int(q["z"]))
				if not cel.has(c):
					continue
				if (staand and (c.z == 4 or c.z == 11) and c.y >= 9) \
						or (not staand and (c.x == mx - 4 or c.x == mx + 1)):
					q["k"] = FLES_D
			return
		"vleugeltjes":
			# two lobes a side, one voxel thin: a white rim, lilac inside, a pink spot
			for kant in [0, 1]:
				for lob in [[1.5, 4.6, 3.3, 3.9], [-2.4, 1.8, 2.4, 2.1]]:
					var ra: float = lob[2]
					var rb: float = lob[3]
					for i in range(-5, 6):
						for j in range(-5, 6):
							var d := pow(float(i) / ra, 2.0) + pow(float(j) / rb, 2.0)
							if d > 1.0:
								continue
							var kl := VLEUGEL_L if d > 0.62 else (VLEUGEL_STIP if d < 0.12 else VLEUGEL)
							if staand:
								# flat behind the back, out to both sides
								var y := 12 + JsGetal.rond(float(lob[1])) + j
								var uit := 5.6 + float(lob[0]) * 0.5
								var z := JsGetal.rond(7.5 + (uit if kant == 1 else -uit)) + (i if kant == 1 else -i)
								erbij.append({"x": xrug + JsGetal.rond(lean * float(y) / 18.0),
									"y": y, "z": z, "k": kl})
							else:
								var z := 11 if kant == 1 else 4
								var voet := int(top.get(Vector2i(mx, z), ytop))
								erbij.append({"x": mx + JsGetal.rond(float(lob[0])) + i - (1 if kant == 0 else 0),
									"y": voet + JsGetal.rond(float(lob[1])) + j, "z": z, "k": kl})
	for q in erbij:
		var key := Vector3i(int(q["x"]), int(q["y"]), int(q["z"]))
		if bezet.has(key) or int(q["y"]) < 1:
			continue
		bezet[key] = true
		v.append(q)

## A cowboy hat: a wide brim that curls up at both sides, a crown with a dent
## and a dark band.  Three layers over the eyes.
static func cowboyhoed(v: Array, k: Array, y0: int) -> void:
	var cx: float = k[0]
	var rx: float = float(k[2]) * 1.15
	var rz: float = float(k[3]) * 1.15
	var n0 := v.size()
	ArtVorm.ell(v, cx, y0, 7.5, rx, 0.5, rz, COWBOY, {"e": 2.4})
	for i in range(n0, v.size()):
		if absf(float(v[i]["z"]) - 7.5) > rz - 1.3:
			v[i]["y"] = y0 + 1
	n0 = v.size()
	var kr := maxf(1.5, float(k[2]) - 1.5)
	var kz := maxf(1.7, float(k[3]) - 1.8)
	ArtVorm.ell(v, cx, y0 + 1, 7.5, kr, 2.6, kz, COWBOY, {"e": 3.0, "ymin": y0 + 1})
	var weg: Array = []
	for i in range(n0, v.size()):
		if int(v[i]["y"]) == y0 + 1:
			v[i]["k"] = COWBOY_D
		elif int(v[i]["y"]) == y0 + 3 and absf(float(v[i]["z"]) - 7.5) < 1.0:
			weg.append(i)
	weg.reverse()
	for i in weg:
		v.remove_at(i)

## A woolly hat: a dome over the top of the head with a turned-up cream rim, a
## cream stripe and a pompon.
static func muts(v: Array, k: Array, y0: int) -> void:
	var cx := float(k[0]) - 0.4
	var rx := maxf(1.7, float(k[2]) - 0.5)
	var rz := maxf(1.9, float(k[3]) - 0.6)
	var n0 := v.size()
	ArtVorm.ell(v, cx, y0, 7.5, rx, 2.9, rz, MUTS, {"e": 2.5, "ymin": y0})
	for i in range(n0, v.size()):
		var y := int(v[i]["y"])
		if y == y0:
			v[i]["k"] = MUTS_RAND
		elif y == y0 + 1 and (int(v[i]["x"]) + int(v[i]["z"])) % 2 == 0:
			v[i]["k"] = MUTS_RAND
	ArtVorm.bx(v, JsGetal.rond(cx), y0 + 3, 7, 2, 2, 2, MUTS_RAND)

## A wreath of flowers: the crown's ring in leaf green, a flower on every other
## cell — pink, yellow, white.
static func bloemenkrans(v: Array, k: Array, y0: int) -> void:
	var cx: float = k[0]
	var r := maxf(1.6, minf(float(k[2]), float(k[3])) - 1.2)
	var bloemen := [FEEST, GOUD, WIT]
	for x in range(JsGetal.vloer(cx - r - 1.0), JsGetal.plafond(cx + r + 1.0) + 1):
		for z in range(JsGetal.vloer(7.5 - r - 1.0), JsGetal.plafond(7.5 + r + 1.0) + 1):
			var d := Vector2(float(x) - cx, float(z) - 7.5).length()
			if d > r + 0.5 or d < r - 0.8:
				continue
			v.append({"x": x, "y": y0, "z": z, "k": KRANS})
			if (x + z) % 2 == 0:
				var kl: Color = bloemen[posmod(x + z * 2, 6) / 2]
				v.append({"x": x, "y": y0 + 1, "z": z, "k": kl})

## A cuddly toy held against the chest, as the ball is (`bal`): a small bear —
## a round body, a head with two ears and a light snout, a red bow.
static func knuffel(v: Array, h: Array) -> void:
	var sx := JsGetal.rond(h[0])
	var k := huid(v, sx - 2, sx, -(1 << 30), 1 << 30)
	if k.is_empty():
		return
	var cy := JsGetal.rond(k[1] + (k[2] - k[1]) * 0.45)
	var n0 := v.size()
	var onder := py_max(v, 0, n0)
	var cz := float(k[0]) + 1.6
	ArtVorm.ell(v, sx + 1.5, cy, cz, 2.1, 2.3, 2.1, KNUFFEL, {"e": 2.2})
	ArtVorm.ell(v, sx + 1.5, cy + 3.6, cz, 1.9, 1.7, 1.9, KNUFFEL, {"e": 2.2})
	var kz := JsGetal.rond(cz)
	for ez in [kz - 1, kz + 2]:
		v.append({"x": sx + 1, "y": cy + 6, "z": ez, "k": KNUFFEL})
		v.append({"x": sx + 2, "y": cy + 6, "z": ez, "k": KNUFFEL})
	var zak := JsGetal.plafond((py_max(v, n0, v.size()) - onder + 1) / float(ArtVorm.HG))
	if zak > 0:
		for i in range(n0, v.size()):
			v[i]["y"] = int(v[i]["y"]) + zak
		cy += zak
	for i in range(n0, v.size()):
		var q: Dictionary = v[i]
		if int(q["y"]) == cy + 2:
			q["k"] = ROBIJN
		elif int(q["y"]) <= cy and int(q["x"]) >= sx + 2 and absf(float(q["z"]) - cz) < 1.2:
			q["k"] = KNUFFEL_L
		elif int(q["y"]) == cy + 3 and int(q["x"]) >= sx + 3:
			q["k"] = KNUFFEL_L

# ----------------------------------- de tien cadeaus van 2026-12-31
# One per new room, earned and never sold.  Each is ONE big shape in one clear
# colour, because a child sees it across a room on a phone; the rules of the
# wardrobe hold (the face free, at most a fifth of the animal, `test_world`).

## The cells the animal and its clothes fill now.
static func _bezet(v: Array) -> Dictionary:
	var m := {}
	for q in v:
		m[Vector3i(int(q["x"]), int(q["y"]), int(q["z"]))] = true
	return m

## Put `stuk` into `v`, only where nothing is yet and never under the floor.
static func _erbij(v: Array, stuk: Array, laag := 0) -> void:
	var bezet := _bezet(v)
	for q in stuk:
		var key := Vector3i(int(q["x"]), int(q["y"]), int(q["z"]))
		if bezet.has(key) or key.y < laag:
			continue
		bezet[key] = true
		v.append(q)

## Lift what was added from index `n0` on until it hangs no lower on the glass
## than the animal did: a sleeper would hold it through the edge of his bed.
static func _niet_onder_hem(v: Array, n0: int) -> void:
	if n0 <= 0 or n0 >= v.size():
		return
	var zak := JsGetal.plafond((py_max(v, n0, v.size()) - py_max(v, 0, n0) + 1) / float(ArtVorm.HG))
	if zak > 0:
		for i in range(n0, v.size()):
			v[i]["y"] = int(v[i]["y"]) + zak

## A builder's hard hat (de liftkamer): a high yellow dome with a pale ridge
## over the middle, a brim with a short peak in front, and a lamp.  `y0` is the
## layer over the eyes; one layer of lining under it, so it never floats.
static func bouwhelm(v: Array, k: Array, y0: int) -> void:
	var cx := float(k[0]) - 0.2
	# the goose's small head, and the frog whose eyes are the top of his: no ridge
	var klein: bool = float(k[3]) < 4.0
	var plat: bool = klein or float(k[2]) < 3.7
	var rx := maxf(2.6, float(k[2]) - 0.1)
	var rz := maxf(3.0, float(k[3]) - 0.4)
	ArtVorm.ell(v, cx, y0 - 1, 7.5, rx - 1.0, 0.5, rz - 1.0, HELM_D, {"e": 2.4})
	ArtVorm.ell(v, cx, y0, 7.5, rx + 0.7, 0.5, rz + 0.8, HELM_D, {"e": 2.4})
	ArtVorm.ell(v, cx + rx - 0.6, y0, 7.5, 2.2, 0.5, rz - 1.4, HELM_D, {"e": 2.6})
	var n0 := v.size()
	ArtVorm.ell(v, cx, y0, 7.5, rx, 3.4, rz, HELM, {"e": 2.4, "ymin": y0})
	var top := {}
	for i in range(n0, v.size()):
		var x := int(v[i]["x"])
		var z := int(v[i]["z"])
		if z == 7 or z == 8:
			var key := Vector2i(x, z)
			top[key] = maxi(int(top.get(key, -99)), int(v[i]["y"]))
			if plat:
				v[i]["k"] = HELM_L
	if not plat:
		for key in top:
			v.append({"x": key.x, "y": int(top[key]) + 1, "z": key.y, "k": HELM_L})
	# the lamp on its front
	ArtVorm.bx(v, JsGetal.vloer(cx + rx), y0 + 1, 6 if not klein else 7, 2 if not klein else 1, 2,
		4 if not klein else 2, HELM_LAMP)

## An air tank (het aquarium): one fat yellow bottle with a dark band and a tap,
## lying along the back of an animal on four legs and standing behind the
## upright penguin.
static func duikfles(v: Array, R: Dictionary) -> void:
	var stuk: Array = []
	var cx: float = R["cx"]
	if bool(R["staand"]):
		var lean := int(R["lean"])
		var bx0 := JsGetal.rond(cx - float(R["rx"])) - 2
		for y in range(4, 19):
			var rr := 2.9 if y > 4 and y < 17 else 1.8
			for x in range(-3, 4):
				for z in range(-3, 4):
					if x * x + z * z > rr * rr:
						continue
					stuk.append({"x": bx0 + x + JsGetal.rond(lean * float(y) / 18.0), "y": y, "z": 9 + z,
						"k": FLES_D if y == 12 else (FLES_L if y > 15 else FLES)})
		ArtVorm.bx(stuk, bx0 + lean, 19, 9, 1, 2, 1, FLES_D)
		ArtVorm.bx(stuk, bx0 - 1 + lean, 21, 8, 3, 1, 3, FLES_D)
	else:
		# its lowest layer sinks into the back, so it lies there and does not float
		var y0 := JsGetal.vloer(float(R["cy"]) + float(R["ry"]))
		var x0 := JsGetal.rond(cx) - 7
		for x in range(x0, x0 + 9):
			var eind: bool = x == x0 or x == x0 + 8
			for j in 6:
				for z in 6:
					var dy := absf(float(j) - 2.5)
					var dz := absf(float(z) - 2.5)
					if dy + dz > (3.0 if eind else 4.0):
						continue
					stuk.append({"x": x, "y": y0 + j, "z": 5 + z,
						"k": FLES_D if x == x0 + 3 else (FLES_L if x >= x0 + 7 else FLES)})
		# the tap: a neck, and a wheel that stands up over it
		ArtVorm.bx(stuk, x0 + 9, y0 + 2, 7, 2, 2, 2, FLES_D)
		ArtVorm.bx(stuk, x0 + 9, y0 + 4, 6, 2, 1, 4, FLES_D)
	_erbij(v, stuk)

## A suitcase (de kelder), carried at the side: red with two pale straps, pale
## corners and a handle on top.
static func koffertje(v: Array, h: Array) -> void:
	var sx := JsGetal.rond(h[0])
	var k := huid(v, sx - 4, sx + 3, -(1 << 30), 1 << 30)
	if k.is_empty():
		return
	var n0 := v.size()
	var z := int(k[0]) + 1
	var x := sx - 4
	ArtVorm.bx(v, x, 1, z, 9, 6, 3, KOFFER)
	for i in range(n0, v.size()):
		var qx := int(v[i]["x"]) - x
		var qy := int(v[i]["y"])
		if qx == 2 or qx == 6:
			v[i]["k"] = KOFFER_L
		elif (qx == 0 or qx == 8) and (qy == 1 or qy == 6):
			v[i]["k"] = KOFFER_L
	ArtVorm.bx(v, x + 3, 7, z + 1, 1, 2, 1, KOFFER_D)
	ArtVorm.bx(v, x + 5, 7, z + 1, 1, 2, 1, KOFFER_D)
	ArtVorm.bx(v, x + 4, 8, z + 1, 1, 1, 1, KOFFER_D)
	_niet_onder_hem(v, n0)

## A towel wound round the head (het badhuis): a thick fold over the brow and
## a twisted bun on top like a whipped ice cream, leaning back a little.
static func handdoek(v: Array, k: Array, y0: int) -> void:
	var cx: float = k[0]
	var klein: bool = float(k[3]) < 4.0
	var rx := maxf(2.7, float(k[2]))
	var rz := maxf(3.1, float(k[3]))
	var n0 := v.size()
	ArtVorm.ell(v, cx - 0.4, y0 - 1, 7.5, rx - 0.9, 0.5, rz - 0.7, DOEK, {"e": 2.4})
	# on the goose and on the frog (flat on top) a layer less
	var maat := [1.06, 1.06, 0.82, 0.55] if klein or float(k[2]) < 3.7 else [1.06, 1.06, 0.88, 0.7, 0.42]
	for i in maat.size():
		ArtVorm.ell(v, cx - 0.4 - 0.3 * i, y0 + i, 7.5, rx * float(maat[i]), 0.5,
			(rz - 0.2) * float(maat[i]), DOEK, {"e": 2.3})
	for i in range(n0, v.size()):
		var q: Dictionary = v[i]
		var laag := int(q["y"]) - y0
		# broad slanting stripes that run on round the corner: the twist
		if posmod(int(q["z"]) - int(q["x"]) + laag * 2, 8) < 3:
			q["k"] = DOEK_L

## Candy floss (de kermis), as big as the head: a pink cloud, wide on top and
## narrow where the thin stick goes in, held at the side.  Blue on the pink pig.
static func suikerspin(v: Array, h: Array, kind: String) -> void:
	var sx := JsGetal.rond(h[0])
	var k := huid(v, sx - 2, sx + 1, -(1 << 30), 1 << 30)
	if k.is_empty():
		return
	var kl := SPIN_VARKEN if kind == "varken" else SPIN
	var kl_l := SPIN_VARKEN_L if kind == "varken" else SPIN_L
	var n0 := v.size()
	var z := int(k[0]) + 3
	ArtVorm.bx(v, sx, 0, z, 1, 6, 1, SPIN_STOK)
	var wolk: Array = []
	ArtVorm.ell(wolk, sx, 6.4, z, 2.4, 1.9, 2.4, kl, {"e": 2.0})
	ArtVorm.ell(wolk, sx, 10.0, z, 4.2, 3.0, 3.6, kl, {"e": 2.2})
	ArtVorm.ell(wolk, sx - 0.6, 13.0, z, 2.6, 1.9, 2.4, kl, {"e": 2.0})
	for q in wolk:
		# a few light tufts, in twos so they read as fluff and not as spots
		if posmod(int(q["x"]) / 2 * 3 + int(q["y"]) * 5 + int(q["z"]) / 2 * 4, 7) == 0:
			q["k"] = kl_l
	_erbij(v, wolk)
	_niet_onder_hem(v, n0)

## A clown's ruff (het circus): a wide pleated disc in red and yellow petals
## with a scalloped edge.  On four legs it stands up behind the eyes like a
## flower round the face — an animal without a neck wears it as well as one with
## big ears; on the goose and the penguin, whose neck goes up, it lies round the
## neck like a plate.  `k` is the head, `h` the neck (`ankers`).
static func clownskraag(v: Array, kind: String, k: Array, h: Array) -> void:
	var as_ := Vector2(0.94, 0.34)
	var m := Vector2(float(k[0]) - float(k[2]) * 0.75, float(k[1]) - 5.6)
	var ra := 8.6
	var rb := float(k[3]) + 4.4
	match kind:
		"gans", "pinguin":
			var d := Vector2(float(h[2]) - float(h[0]), float(h[3]) - float(h[1]))
			as_ = d.normalized()
			m = Vector2(float(h[0]), float(h[1])) + d * (0.3 if kind == "gans" else 0.5)
			ra = 5.6 if kind == "gans" else 7.2
			rb = 7.0 if kind == "gans" else 8.4
		"olifant":
			rb += 1.2
			ra = 9.4
		"kikker":
			ra = 8.0
	var stuk: Array = []
	var na := JsGetal.plafond(ra) + 2
	var nb := JsGetal.plafond(rb) + 1
	for x in range(JsGetal.vloer(m.x) - na, JsGetal.plafond(m.x) + na + 1):
		for y in range(JsGetal.vloer(m.y) - na, JsGetal.plafond(m.y) + na + 1):
			var p := Vector2(x, y) - m
			if absf(p.dot(as_)) > 0.75:
				continue
			var u := p.dot(Vector2(-as_.y, as_.x))
			for z in range(7 - nb, 9 + nb):
				var a := u / ra
				var b := (float(z) - 7.5) / rb
				var hoek := atan2(a, b)
				var s := sqrt(a * a + b * b)
				if s > 0.93 + 0.08 * cos(hoek * 12.0) or s < 0.45:
					continue
				stuk.append({"x": x, "y": y, "z": z,
					"k": KRAAG_A if posmod(int(floor((hoek / TAU) * 12.0 + 0.5)), 2) == 0 else KRAAG_B})
	_erbij(v, stuk, 1)

## A diving mask with a snorkel (de glijbaan): one wide window over both eyes in
## a thick orange-red frame, a voxel off the face.  The eyes are drawn ON the
## glass, so the face keeps its look — and he stares at you like a fish.
static func duikbril(v: Array, kind: String, p: Dictionary) -> void:
	var e := _ogen_van(kind, p)
	var ex: int = e[0]
	var ey: int = e[1]
	var eh: int = e[2]
	var z1: int = e[4]
	var z2: int = e[5]
	# how far the face sticks out behind the glass, and what colour it has there
	var voor := {}
	var vlak := ex + 1
	for q in v:
		var y := int(q["y"])
		var x := int(q["x"])
		if x < ex - 1 or x > ex + 3 or y < ey - 1 or y > ey + eh:
			continue
		var key := y * 64 + int(q["z"])
		if not voor.has(key) or x > int(voor[key][0]):
			voor[key] = [x, q["k"]]
		if y >= ey and y < ey + eh:
			vlak = maxi(vlak, x)
	var stuk: Array = []
	for y in range(ey - 1, ey + eh + 1):
		for z in range(z1 - 1, z2 + 2):
			var rand: bool = y == ey - 1 or y == ey + eh or z == z1 - 1 or z == z2 + 1
			var kl := BRIL if rand else BRIL_GLAS
			if not rand:
				var key := y * 64 + z
				if voor.has(key) and (voor[key][1] == OOG or voor[key][1] == NEUS):
					kl = voor[key][1]
			stuk.append({"x": vlak + 1, "y": y, "z": z, "k": kl})
			if rand:
				stuk.append({"x": vlak, "y": y, "z": z, "k": kl})
	# the strap to the snorkel, and the snorkel itself beside the head
	var zs := -99
	for q in v:
		if int(q["x"]) >= ex - 2 and int(q["x"]) <= ex and int(q["y"]) >= ey and int(q["y"]) <= ey + eh:
			zs = maxi(zs, int(q["z"]))
	for x in range(ex - 1, vlak + 1):
		stuk.append({"x": x, "y": ey + 1, "z": zs + 1, "k": BRIL})
	# (shorter where the eyes already are the top of the animal)
	var hoog := eh + (8 if kind in ["gans", "kikker"] else 9)
	ArtVorm.bx(stuk, ex - 2, ey - 3, zs + 1, 2, hoog, 2, BRIL)
	for q in stuk:
		if int(q["y"]) >= ey - 3 + hoog - 2 and int(q["x"]) < ex:
			q["k"] = WIT
	_erbij(v, stuk, 1)

## The chain of the watch below: the pearls' ring in two golds.
static func horlogeketting(v: Array, h: Array) -> void:
	parels(v, h, HORLOGE, HORLOGE_D)

## The dial as flat cells [i, j, colour] round its middle, the crown on top:
## eight wide and eight high with the corners off — round, not a gear wheel.
static func wijzerplaat() -> Array:
	var plat: Array = []
	for i in 8:
		for j in 8:
			var a := absf(float(i) - 3.5)
			var b := absf(float(j) - 3.5)
			if a + b > 5.0:
				continue
			var kl := HORLOGE_W
			if a > 3.0 or b > 3.0 or a + b > 4.0:
				kl = HORLOGE
			elif (i == 3 and j >= 3) or (j == 3 and i >= 3 and i <= 5):
				kl = WIJZER
			plat.append([i - 3, j - 3, kl])
	for i in 2:
		plat.append([i, 5, HORLOGE_D])
		plat.append([i, 6, HORLOGE])
	return plat

## A pocket watch as big as a plate (de klokzolder): at the side — on the
## upright penguin on his white belly — a round gold watch with a white face and
## two hands.  It hangs on the skin of the finished pose, as the ball does;
## `opzij`: further back, for an animal who also holds something at that side.
static func zakhorloge(v: Array, kind: String, p: Dictionary, h: Array, opzij := false) -> void:
	var n0 := v.size()
	var plat := wijzerplaat()
	var stuk: Array = []
	if kind == "pinguin":
		# on his belly: the trunk's own front, for bowing his beak hangs before it
		var x := -99
		for c in romp(kind, p)["cel"]:
			if c.z >= 5 and c.z <= 10 and c.y >= 4 and c.y <= 12:
				x = maxi(x, c.x)
		var cy := 4 if p["lig"] else 8
		for c in plat:
			stuk.append({"x": x + 1, "y": cy + int(c[1]), "z": 8 - int(c[0]), "k": c[2]})
	else:
		var sx := JsGetal.rond(h[0]) - (1 if kind == "kikker" else 3) - (5 if opzij else 0)
		var k := huid(v, sx - 3, sx + 4, -(1 << 30), 1 << 30)
		if k.is_empty():
			return
		var cy := JsGetal.rond(k[1] + (k[2] - k[1]) * 0.42)
		for c in plat:
			stuk.append({"x": sx + int(c[0]), "y": cy + int(c[1]), "z": int(k[0]) + 1, "k": c[2]})
			if c[2] != HORLOGE and int(c[1]) < 5:
				stuk.append({"x": sx + int(c[0]), "y": cy + int(c[1]), "z": int(k[0]), "k": HORLOGE_D})
	_erbij(v, stuk)
	_niet_onder_hem(v, n0)

## Skis (de berghut): one long red plank under the paws of each side, its tip
## curled up in front.  In the walk the two slide past each other.  They go under
## the finished pose, so they stay straight under a sitter and a sleeper; the
## soles are painted before it (`bouw`), when a paw is still a paw.
static func skis(v: Array, kind: String, p: Dictionary) -> void:
	var rand := [[99, -99, 99, -99], [99, -99, 99, -99]]
	for q in soort(kind, pose_van("rust")):
		if int(q["y"]) > 0:
			continue
		var r: Array = rand[0 if int(q["z"]) < 8 else 1]
		r[0] = mini(r[0], int(q["x"]))
		r[1] = maxi(r[1], int(q["x"]))
		r[2] = mini(r[2], int(q["z"]))
		r[3] = maxi(r[3], int(q["z"]))
	var stap := int(p["stap"])
	var stuk: Array = []
	for kant in 2:
		var r: Array = rand[kant]
		if int(r[1]) < 0:
			continue
		var uit := 0
		if stap > 0:
			uit = 2 if (stap == 1) == (kant == 0) else -2
		var x0 := int(r[0]) - 3 + uit
		var x1 := int(r[1]) + 7 + uit
		# three wide, at the outer side of the paw: a gap shows between the two
		var z0 := int(r[2]) if kant == 0 else int(r[3]) - 2
		for z in range(z0, z0 + 3):
			for x in range(x0, x1 + 1):
				var kl := SKI_L if x == x1 - 5 or x == x1 - 4 else SKI
				stuk.append({"x": x, "y": maxi(0, x - x1 + 3) if x > x1 - 3 else 0, "z": z, "k": kl})
				if x == x1 - 2 or x == x1 - 1:
					stuk.append({"x": x, "y": x - x1 + 2, "z": z, "k": kl})
	_erbij(v, stuk)

## The fixed order turns a list into one cache key; unknown names drop out.
static func acc_sleutel(lijst) -> String:
	if lijst == null:
		return ""
	var lst: Array = []
	if typeof(lijst) == TYPE_STRING:
		if (lijst as String).is_empty():
			return ""
		lst = Array((lijst as String).split(","))
	elif typeof(lijst) == TYPE_ARRAY or typeof(lijst) == TYPE_PACKED_STRING_ARRAY:
		lst = Array(lijst)
	else:
		return ""
	var uit: Array[String] = []
	for naam in ACC_NAMEN:
		if lst.has(naam):
			uit.append(naam)
	return ",".join(uit)

## The finished voxel list of one guest: species, pose and outfit.
##
## `pak` and `vacht` are the STAFF's (`ArtPersoneel`, 2026-12-20): a costume
## over the outfit and another coat.  Both empty = a guest, exactly as before.
static func bouw(kind: String, pose: String, sleutel: String, pak := "", vacht := "") -> Array:
	var p: Dictionary = pose_van(pose)
	var pal := ArtPersoneel.vacht(vacht)
	if not pal.is_empty():
		p = p.duplicate()
		p["pal"] = pal
	var v := soort(kind, p)
	var buk := float(p.get("buk", 0))
	var acc := sleutel.split(",") if not sleutel.is_empty() else PackedStringArray()
	if not ArtPersoneel.heeft_pak(pak):
		pak = ""
	if acc.is_empty() and pak.is_empty():
		if p["lig"]:
			return liggen(v)
		if p["zit"]:
			return zitten(v)
		return bukken(v, buk) if buk > 0.0 else v
	var a := ankers(kind, p)
	# the neck first, then paws and eyes, and the hat last: it sits over all
	# of it.  With only the HTML's pieces this is the HTML's order exactly.
	# 2026-12-28: the clothes go on first — a scarf lies over a jumper — and
	# then what hangs on the back
	for naam in LIJF_NAMEN:
		if acc.has(naam):
			lijf(v, kind, p, naam)
	for naam in RUG_NAMEN:
		if acc.has(naam):
			rug(v, kind, p, naam)
	var maat := sjaal_maat(kind)
	if acc.has("sjaaltje"):
		sjaaltje(v, a["hals"], maat)
	if acc.has("streepsjaal"):
		var o := maat.duplicate()
		o["kl"] = STREEP_KL
		o["fr"] = WIT
		o["streep"] = WIT
		sjaaltje(v, a["hals"], o)
	if acc.has("parels"):
		parels(v, a["hals"])
	if acc.has("das"):
		das(v, a["hals"])
	if acc.has("bandana"):
		var ob := maat.duplicate()
		ob["kl"] = BANDANA
		ob["fr"] = BANDANA
		ob["slip"] = 3
		ob["breed"] = 2
		sjaaltje(v, a["hals"], ob)
	if acc.has("belletjes"):
		belletjes(v, a["hals"])
	if acc.has("medaille"):
		medaille(v, a["hals"])
	if acc.has("clownskraag"):
		clownskraag(v, kind, a["kop"], a["hals"])
	if acc.has("zakhorloge"):
		horlogeketting(v, a["hals"])
	for naam in ["gympjes", "laarsjes", "sokjes", "slofjes",
			"zwemvliezen", "pantoffels", "regenlaarsjes", "rolschaatsen"]:
		if acc.has(naam):
			schoenen(v, naam, kind)
	if acc.has("skis"):
		for q in v:
			if int(q["y"]) == 0:
				q["k"] = SKI
	if acc.has("zonnebril"):
		zonnebril(v, kind, p)
	if acc.has("sterrenbril"):
		zonnebril(v, kind, p, GOUD, STER_GLAS)
	if acc.has("duikbril"):
		duikbril(v, kind, p)
	if acc.has("hoedje"):
		if kind == "gans":
			hoedje(v, a["kop"], 1, 0.6)
		elif kind == "kikker":
			hoedje(v, a["kop"], 1, 0.0)      # its eyes are the top of its head
		else:
			hoedje(v, a["kop"])
	var hoed_y := maxi(_kop_vrij(kind, p), JsGetal.vloer(float(a["kop"][1])) - 1)
	if acc.has("pet"):
		pet(v, a["kop"], hoed_y)
	if acc.has("strohoed"):
		strohoed(v, a["kop"], hoed_y)
	if acc.has("strik"):
		strik(v, a["kop"], hoed_y + 1)
	if acc.has("kroon"):
		kroon(v, a["kop"], hoed_y + 1)
	if acc.has("feestmuts"):
		feestmuts(v, a["kop"], hoed_y + 1)
	if acc.has("bloem"):
		bloem(v, a["kop"], hoed_y + 1)
	if acc.has("tiara"):
		kroon(v, a["kop"], hoed_y + 1, TIARA_KL, TIARA_BAND, SAFFIER)
	if acc.has("sterrenkroon"):
		kroon(v, a["kop"], hoed_y + 1, STERKROON, NACHTBAND, WIT)
	if acc.has("cowboyhoed"):
		cowboyhoed(v, a["kop"], hoed_y)
	if acc.has("muts"):
		muts(v, a["kop"], hoed_y)
	if acc.has("bloemenkrans"):
		bloemenkrans(v, a["kop"], hoed_y + 1)
	# the two big ones sit a layer over the eyes, so their brim hides neither (on
	# the cat two: her eyes stand right under the edge of her head)
	var oog := _ogen_van(kind, p)
	var hoed_g := maxi(hoed_y, int(oog[1]) + int(oog[2]) + (2 if kind == "poes" else 1))
	if acc.has("bouwhelm"):
		bouwhelm(v, a["kop"], hoed_g)
	if acc.has("handdoek"):
		handdoek(v, a["kop"], hoed_g)
	if not pak.is_empty():
		ArtPersoneel.kleed(v, kind, p, a, pak, hoed_y)
	# Hat and scarf sit on the animal and sink with the pose; the ball goes on
	# AFTER, against the skin of the already-squashed model.
	if p["lig"]:
		v = liggen(v)
	elif p["zit"]:
		v = zitten(v)
	elif buk > 0.0:
		v = bukken(v, buk)
	if not pak.is_empty():
		ArtPersoneel.kleed(v, kind, p, a, pak, hoed_y, true)
	if acc.has("skis"):
		skis(v, kind, p)
	if acc.has("zakhorloge"):
		var houdt := false
		for naam in acc:
			houdt = houdt or slot_van(naam) == "speel"
		zakhorloge(v, kind, p, a["hals"], houdt)
	if acc.has("bal"):
		bal(v, a["hals"], BAL_KL_VARKEN if kind == "varken" else BAL_KL)
	if acc.has("pompoen"):
		bal(v, a["hals"], POMPOEN, POMPOEN_STEEL)
	if acc.has("goudbal"):
		bal(v, a["hals"], GOUD, WIT)
	if acc.has("knuffel"):
		knuffel(v, a["hals"])
	if acc.has("koffertje"):
		koffertje(v, a["hals"])
	if acc.has("suikerspin"):
		suikerspin(v, a["hals"], kind)
	return v

# ------------------------------------------------------------------- voerbakje

## The round dish around (KOM_CX, KOM_CZ).  `groot` is the world size; the card
## size is the small one.  Voxels of the FRONT wall carry `voor = 1`: they are
## drawn after the animal, so it can bite into the bowl.
static func kom_vox(niv: int, groot: bool) -> Array:
	var v: Array = []
	var cel: Array = []
	var R := 6.3 if groot else KOM_R
	var HH := 6 if groot else KOM_H
	var BOD := 3 if groot else 2
	var grens := (KOM_CX + KOM_CZ + R * 0.72) if groot else float(KOM_VOOR)
	var x0 := JsGetal.vloer(KOM_CX - R)
	var x1 := JsGetal.plafond(KOM_CX + R)
	var z0 := JsGetal.vloer(KOM_CZ - R)
	var z1 := JsGetal.plafond(KOM_CZ + R)
	var tel := 0
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			var q := pow(absf((x - KOM_CX) / R), 2.5) + pow(absf((z - KOM_CZ) / R), 2.5)
			if q > 1.0:
				continue
			var mid := q < (0.36 if groot else 0.30)
			var voor := 1 if (not mid and (x + z) >= grens) else 0
			if mid:
				ArtVorm.bx(v, x, 0, z, 1, BOD, 1, KOM["schaal"])
				cel.append([x, z, q, tel])
				tel += 1
			else:
				ArtVorm.bx(v, x, 0, z, 1, HH, 1, KOM["schaal"])
				ArtVorm.verf(v, x, x, HH - 1, HH - 1, z, z, KOM["rand"])
				if voor == 1:
					for i in range(v.size() - HH, v.size()):
						v[i]["voor"] = 1
	# kibble: fill from the centre outward (a stable sort, as in the browser)
	cel.sort_custom(func(a, b): return a[2] < b[2] if a[2] != b[2] else a[3] < b[3])
	var trap := [0, 10, 21, 34, 50] if groot else [0, 3, 6, 10, 15]
	var n: int = trap[niv] if niv >= 0 and niv < trap.size() else 0
	var j := 0
	while j < n and j < cel.size() * 2:
		var c: Array = cel[j % cel.size()]
		var laag := BOD + (0 if j < cel.size() else 1)
		v.append({"x": c[0], "y": laag, "z": c[1],
			"k": KOM["brok2"] if j % 3 == 2 else KOM["brok"]})
		j += 1
	return v

## `Art.niveau(aantal, per)` — how full the bowl looks, 0..4.
static func niveau(aantal: int, per: int) -> int:
	if aantal == 0:
		return 0
	var f := float(aantal) / float(per) if per > 0 else 1.0
	return maxi(1, mini(4, JsGetal.plafond(f * 4.0)))
