#!/usr/bin/env bash
# tools/staand.sh <uitmap> [profiel]   — every room and the first card of every game, on
# an upright phone (default s23), many at once.  Meant for the AMD box:
#   HAAL=tmp/staand/voor tools/amd.sh 'tools/staand.sh tmp/staand/voor'
#   LIJST="tuin tuin:tobbe" tools/staand.sh tmp/uit galaxy-a      # only these
# A line is <kamer> or <kamer>:<spel>.  TEGELIJK=12, WACHT=9000 (ms after the tap).
# EXTRA="--antwoord schrijf" = more options for kiek.js (as a new hotel answers).
# An upright TABLET: tools/staand.sh tmp/uit "768x1024@2:ipad" (laid out as a big phone).
set -u
uit=$1; profiel=${2:-s23}
kamers="receptie gang kamer1 kamer2 keuken bakkerij tuin zwembad kas postkamer winkels speelzaal muziekkamer dakterras wasserij liftkamer aquarium kelder badhuis kermis circus glijbaan klokzolder berghut raketbasis"
spellen="receptie:bel receptie:sleutels receptie:snoeppot receptie:meubels gang:wekker gang:kegels gang:boeking kamer1:knikkers kamer2:ballon keuken:voerkar keuken:taart keuken:snoeper bakkerij:koekjes bakkerij:recept bakkerij:trommel tuin:tobbe tuin:hinkel tuin:poortjes tuin:pootjes zwembad:zwembad zwembad:ranja zwembad:eendjes kas:oogst kas:weeg kas:hekjes kas:groei postkamer:post postkamer:nota postkamer:route postkamer:weegpost winkels:hoeden winkels:sjaals winkels:schoenen winkels:kraam winkels:luxe winkels:foto winkels:paskamer speelzaal:spiegel speelzaal:wip speelzaal:bouwplan speelzaal:sjoel muziekkamer:band muziekkamer:pakje dakterras:sterren dakterras:groepsfoto dakterras:feesttafel dakterras:film wasserij:was wasserij:machine liftkamer:uitstap aquarium:peilglas kelder:koffertoren badhuis:mozaiek kermis:kopvanjut circus:tonnen glijbaan:glijden klokzolder:torenklok berghut:ijswand raketbasis:aftellen"
lijst="${LIJST:-$kamers $spellen}"
mkdir -p "$uit" "$uit/log"
export uit profiel WACHT=${WACHT:-9000} GASTEN=${GASTEN:-5} BAND=${BAND:-4} EXTRA="${EXTRA:-}"
een() {
  k=${1%%:*}; s=${1#*:}; naam=${1/:/-}
  tik=(); [ "$1" != "$k" ] && { [ "$s" = bel ] && tik=(--tik bel) || tik=(--tik "spel_$s"); tik+=(--wacht "$WACHT"); }
  node tools/kiek.js --kamer "$k" --gasten "$GASTEN" --band "$BAND" --viewport "$profiel" "${tik[@]}" $EXTRA \
    --uit "$uit/log/$naam" > "$uit/log/$naam.txt" 2>&1
  f=$(ls "$uit/log/$naam/"*-3-*.png 2>/dev/null | head -1); [ ${#tik[@]} -eq 0 ] && f=$(ls "$uit/log/$naam/"*-2-*.png 2>/dev/null | head -1)
  [ -n "$f" ] && cp "$f" "$uit/$naam.png"
  echo "$1 $(tail -1 "$uit/log/$naam.txt")"
}
export -f een
echo $lijst | tr ' ' '\n' | xargs -P "${TEGELIJK:-12}" -I{} bash -c 'een {}'
