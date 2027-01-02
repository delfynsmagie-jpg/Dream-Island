#!/bin/bash
# Plusieurs copies du jeu se parlent sur cette machine, sans image, chacune avec sa partie.
#   bash tests/duos.sh [ws:|relais:|deux:]scène[:amis] …
# sans préfixe : par le réseau local ; « ws: » : par le petit serveur (dossier serveur, port 8787) ; « relais: » : ses rencontres en ville ;
# « deux: » : les deux à la fois.
# Une scène ratée est rejouée une fois : deux jeux au même instant se gênent parfois. Deux échecs de suite, et l'essai échoue.
OUT=${OUT:-captures-duos}
SERVEUR=ws://127.0.0.1:8787/ville
RATES=0
mkdir -p "$OUT"

un() { # scène, amis, réglage du serveur, dossier
  local s=$1 n=$2 srv=$3 c=$4 k
  rm -rf "$c"; mkdir -p "$c"
  joueur() {
    local d=$c/$1$2
    mkdir -p "$d/data" "$d/conf"
    XDG_DATA_HOME=$d/data XDG_CONFIG_HOME=$d/conf timeout ${T:-900} godot --headless -d --profiling --path . --max-fps 30 res://tests/duo.tscn -- \
      role=$1 num=$2 $srv commun=$c scene=$s amis=$n dossier=$d/captures $PLUS > "$c/$1$2.log" 2>&1
  }
  joueur hote 1 &
  for k in $(seq 1 $n); do sleep 1; joueur ami $k & done
  wait
  local bien=0
  for f in "$c"/*.log; do
    grep -aqE "RESULTAT reussis=[0-9]+ echecs=0" "$f" && ! grep -aqE "SCRIPT ERROR|SHADER ERROR" "$f" && bien=$((bien + 1))
  done
  [ $bien -eq $((n + 1)) ]
}

for x in "$@"; do
  srv=""
  case "$x" in ws:*) srv="serveur=$SERVEUR"; x=${x#ws:} ;; relais:*) srv="relais=$SERVEUR"; x=${x#relais:} ;; deux:*) srv="serveur=$SERVEUR relais=$SERVEUR"; x=${x#deux:} ;; esac
  s=${x%%:*}; n=1; [ "$x" != "$s" ] && n=${x#*:}
  bon=non
  for essai in 1 2; do
    c=$(mktemp -d /tmp/duo_${s}_XXXX)
    debut=$SECONDS
    un "$s" "$n" "$srv" "$c" && bon=oui
    mkdir -p "$OUT/${s}_$essai"; cp "$c"/*.log "$OUT/${s}_$essai/"
    echo "== $s (essai $essai, $((SECONDS - debut)) s) : $([ $bon = oui ] && echo bien || echo RATÉ)"
    for f in "$c"/*.log; do
      echo "   $(basename "$f" .log) : $(grep -aoE 'RESULTAT.*' "$f" | tail -1)"
      [ $bon = oui ] || grep -aE "ECHEC|SCRIPT ERROR|          at: .*gd" "$f" | cut -c1-260 | sort -u | head -20
    done
    [ $bon = oui ] && break
  done
  [ $bon = oui ] || RATES=$((RATES + 1))
done
echo "DUOS rates=$RATES"
exit $((RATES > 0))
