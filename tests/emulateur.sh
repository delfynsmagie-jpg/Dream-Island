#!/bin/bash
# Lance le jeu sur un émulateur Android de GitHub. Chaque émulateur joue un groupe d'étapes :
#   histoire   la vraie APK, puis le début du jeu        voisins, village, ville, animaux, grotte, loisirs, aventures, defis, mer, large, ciel   la suite
#   hasard     un joueur qui touche à tout pendant sept minutes, différent à chaque fabrication
#   reseau     le multijoueur local : l'émulateur et une copie du jeu sur l'ordinateur, chacun hôte à son tour ;
#              puis les deux se retrouvent en ville par internet, si le jeu connaît un serveur et qu'il est ouvert
# Un écran vide, une erreur graphique ou une étape ratée font échouer l'essai.
GROUPE=${1:-histoire}
OUT=captures-emulateur
VRAI=com.delfynsmagie.ile.prototype
ESSAI=com.delfynsmagie.ile.essai
FAUTES="linking failed|SHADER ERROR|shader failed to compile|SCRIPT ERROR|E godot *: (USER )?ERROR:|FATAL EXCEPTION|Fatal signal"
RATES=0
mkdir -p $OUT
note() { echo "$1" | tee -a $OUT/appareil.txt; }
rate() { note "RATÉ : $1"; RATES=$((RATES + 1)); }

adb wait-for-device
if [ "$GROUPE" = reseau ]; then
  # deux jeux se partagent la machine, et l'image compte moins que les messages
  adb shell wm size 432x960
  adb shell wm density 170
else
  adb shell wm size 720x1600
  adb shell wm density 280
fi
adb shell settings put system screen_off_timeout 1800000
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global hide_error_dialogs 1
note "Groupe $GROUPE, $(adb shell getprop ro.product.cpu.abilist), Android $(adb shell getprop ro.build.version.release)"

# le système termine son démarrage (réseau, thème) : lancer trop tôt recrée l'application en plein chargement
sleep 60
adb shell am wait-for-broadcast-idle > /dev/null 2>&1 || true

ouvrir() { adb shell monkey -p "$1" -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1; }

lancer() {
  for essai in 1 2 3; do
    ouvrir "$1"
    sleep 12
    if [ -n "$(adb shell pidof "$1")" ]; then note "lancement réussi (essai $essai)"; return 0; fi
    note "lancement interrompu (essai $essai)"
    sleep 15
  done
  return 1
}

photo() { adb exec-out screencap -p > "$OUT/$1.png"; }

# Android garde en mémoire une application que l'on a quittée : elle a encore un numéro, mais plus rien ne joue
ABSENT=0
partie() {
  if [ -z "$(adb shell pidof $ESSAI)" ]; then note "l'application d'essai s'est fermée"; return 0; fi
  if adb shell dumpsys activity activities 2>/dev/null | grep -E "ResumedActivity" | grep -q "$ESSAI"; then ABSENT=0; else ABSENT=$((ABSENT + 1)); fi
  if [ $ABSENT -ge 6 ]; then note "l'application d'essai n'est plus à l'écran"; return 0; fi
  return 1
}

degager() {
  # Sur une machine lente, l'accueil d'Android peut cesser de répondre : sa fenêtre d'alerte recouvre tout, on ferme l'accueil.
  local qui
  qui=$(adb shell dumpsys window windows 2>/dev/null | grep -oE "Application Not Responding: [A-Za-z0-9._]+" | head -1 | sed 's/.*: //')
  [ -n "$qui" ] || return 0
  case "$qui" in com.delfynsmagie*) note "le jeu lui-même ne répond plus"; return 0 ;; esac
  note "« $qui » ne répond plus sur cet Android virtuel : fermé"
  adb shell am force-stop "$qui"
}

# attend un écran riche : un écran uni ou le chargement donnent une image bien plus légère
attendre_image() { # nom, poids minimal en octets, durée maximale en secondes
  local debut=$SECONDS
  while [ $((SECONDS - debut)) -lt "$3" ]; do
    photo "$1"
    if [ "$(stat -c%s "$OUT/$1.png")" -gt "$2" ]; then note "$1 : affiché après $((SECONDS - debut)) s"; return 0; fi
    degager
    sleep 4
  done
  rate "$1 : rien ne s'affiche après $3 s"
  return 1
}

vraie_appli() {
  echo "== La vraie application"
  adb install -r build/island-crossing.apk | tail -1 | tee -a $OUT/appareil.txt
  adb logcat -G 8M
  adb logcat -c
  lancer $VRAI
  photo vraie_1_chargement
  attendre_image vraie_2_titre 700000 420
  # de vrais touchers : le multijoueur local, retour, puis « Nouvelle partie »
  degager
  adb shell input tap 480 550
  sleep 8
  photo vraie_3_multijoueur
  adb shell input keyevent KEYCODE_BACK
  sleep 5
  adb shell input tap 480 462
  sleep 12
  attendre_image vraie_4_creation 400000 90
  # quitter le jeu, puis y revenir : rien ne doit être perdu
  adb shell input keyevent KEYCODE_HOME
  sleep 6
  photo vraie_5_accueil_android
  ouvrir $VRAI
  sleep 10
  attendre_image vraie_6_retour_dans_le_jeu 400000 90
  PID=$(adb shell pidof $VRAI)
  [ -n "$PID" ] || rate "la vraie application s'est fermée"
  adb shell dumpsys meminfo $VRAI | grep -E "TOTAL PSS|Native Heap|Graphics" | head -4 | tee -a $OUT/appareil.txt
  adb logcat -d > $OUT/logcat_vraie_appli.txt
  adb shell am force-stop $VRAI
}

ecrire() { # fichier du téléphone : contenu lu sur l'entrée
  adb shell "run-as $ESSAI sh -c 'mkdir -p files/duo && cat > files/$1'"
}

# Les fenêtres « Enregistrer » et « Ouvrir » appartiennent à Android : le jeu les demande, et c'est ici qu'on y touche.
toucher() { # texte ou identifiant cherché (expression régulière) : touche le premier élément visible qui correspond
  adb shell uiautomator dump /sdcard/ecran.xml > /dev/null 2>&1
  adb exec-out cat /sdcard/ecran.xml > /tmp/ecran.xml
  local ou
  ou=$(python3 -I - "$1" <<'PY'
import re, sys, xml.etree.ElementTree as E
try:
    arbre = E.parse("/tmp/ecran.xml")
except Exception:
    sys.exit()
for n in arbre.iter("node"):
    if any(re.search(sys.argv[1], n.get(c, "")) for c in ("text", "content-desc", "resource-id")) and n.get("enabled") == "true":
        a, b, c, d = map(int, re.findall(r"\d+", n.get("bounds")))
        if c > a and d > b:
            print((a + c) // 2, (b + d) // 2)
            break
PY
)
  [ -n "$ou" ] || return 1
  adb shell input tap $ou
}

FENETRES=0
fenetres() {
  # chaque ligne « FENETRE … » du journal demande une seule fois un geste dans la fenêtre d'Android
  local demandes suite essai
  demandes=$(adb logcat -d | grep -oE "\[parcours\] FENETRE .*" | tr -d '\r')
  [ "$(echo "$demandes" | grep -c FENETRE)" -gt $FENETRES ] || return 0
  FENETRES=$((FENETRES + 1))
  suite=$(echo "$demandes" | sed -n "${FENETRES}p")
  note "fenêtre d'Android demandée : ${suite#*FENETRE }"
  for essai in $(seq 1 20); do
    sleep 4
    degager
    photo "fenetre_${FENETRES}_$essai"
    case "$suite" in
      *enregistrer*) toucher "^(SAVE|Save|ENREGISTRER|Enregistrer)$" && break ;;
      *)
        toucher "^${suite##* }\$" && break      # le nom seul : la loupe à côté cite aussi le fichier
        # le fichier n'est pas dans les récents : on va le chercher dans les téléchargements
        if [ "$essai" = 5 ]; then toucher "^(Show roots|Afficher les racines)$"; sleep 3; toucher "^(Downloads|Téléchargements)$"; fi ;;
    esac
  done
  sleep 4
  photo "fenetre_${FENETRES}_apres"
}

controler() { # journal
  grep -oE "OpenGL API.*" "$1" | tail -1 | cut -c1-160 | tee -a $OUT/appareil.txt
  local n
  # « _start_success » : au lancement, Android referme parfois la fenêtre et la rouvre aussitôt ; le moteur, arrêté avant d'avoir démarré,
  # le note, puis tout repart normalement
  n=$(grep -E "godot|AndroidRuntime|DEBUG|libc" "$1" | grep -v '"!_start_success"' | grep -cE "$FAUTES")
  [ "$n" = 0 ] || rate "$n erreur(s) du moteur dans $(basename "$1")"
}

parcours() {
  echo "== Le parcours automatique : $GROUPE"
  adb install -r build/essai.apk | tail -1
  adb logcat -G 8M
  adb logcat -c
  echo "$GROUPE graine=${GITHUB_RUN_NUMBER:-1} duree=420 depart=vitrine" | ecrire groupe.txt      # les réglages ne servent qu'au joueur au hasard
  lancer $ESSAI
  local fini=non lignes=0 avant=0 muet=0
  for i in $(seq 1 270); do
    sleep 10
    fenetres
    if adb logcat -d | grep -q "PARCOURS_FINI"; then fini=oui; break; fi
    if partie; then break; fi
    # plus un mot depuis cinq minutes : le jeu est figé, inutile d'attendre ; ses dernières lignes disent où
    lignes=$(adb logcat -d | grep -cE "\[(parcours|singe)\]")
    if [ "$lignes" = "$avant" ]; then muet=$((muet + 1)); else muet=0; avant=$lignes; fi
    if [ $muet -ge 30 ]; then
      note "le jeu ne dit plus rien depuis cinq minutes"
      adb logcat -d | grep -E "\[(parcours|singe)\]|godot" | tail -40 | cut -c1-220
      adb shell dumpsys activity activities 2>/dev/null | grep -E "ResumedActivity" | head -3
      break
    fi
  done
  photo dernier_ecran
  adb logcat -d > $OUT/logcat_essai.txt
  adb exec-out run-as $ESSAI tar -cf - files/captures > /tmp/captures.tar 2>/dev/null && tar -xf /tmp/captures.tar -C $OUT --strip-components=2
  grep -oE "\[parcours\].*" $OUT/logcat_essai.txt | tee $OUT/parcours.txt | grep -E "ECHEC|RESULTAT|DEMARRAGE|FINI" || true
  [ "$fini" = oui ] || rate "le parcours n'est pas allé au bout"
  grep -q "ECHEC" $OUT/parcours.txt && rate "$(grep -c "ECHEC" $OUT/parcours.txt) échec(s) dans le parcours"
  # le dossier du jeu vient de son identifiant, pas de son nom : s'il bougeait, tout le monde perdrait sa partie
  [ "$GROUPE" = hasard ] || grep -q "\[parcours\] GROUPE $GROUPE, dossier /data/.*$ESSAI/files" $OUT/logcat_essai.txt || rate "le dossier des parties n'est plus au même endroit"
  controler $OUT/logcat_essai.txt
}

# --- multijoueur local : les deux joueurs s'attendent grâce à de petits fichiers, recopiés d'une machine à l'autre
COMMUN=/tmp/duo
relais() {
  touch $COMMUN/.vus
  while [ ! -e $COMMUN/.stop ]; do
    for f in $(adb shell "run-as $ESSAI ls files/duo" 2>/dev/null | tr -d '\r' | grep '\.flag$'); do
      grep -qxF "$f" $COMMUN/.vus && continue
      adb exec-out "run-as $ESSAI cat files/duo/$f" > "$COMMUN/.$f" && mv "$COMMUN/.$f" "$COMMUN/$f" && echo "$f" >> $COMMUN/.vus
    done
    for p in $COMMUN/*.flag; do
      [ -e "$p" ] || continue
      f=$(basename "$p")
      grep -qxF "$f" $COMMUN/.vus && continue
      adb shell "run-as $ESSAI sh -c 'cat > files/duo/.$f && mv files/duo/.$f files/duo/$f'" < "$p" && echo "$f" >> $COMMUN/.vus
    done
    sleep 0.5
  done
}

duo() { # rôle de l'émulateur, rôle de l'ordinateur, scène, réglages en plus pour les deux
  local tel=$1 ordi=$2 scene=$3 plus=$4 dossier=$OUT/$1_android_$3
  note "--- $scene : Android $tel, ordinateur $ordi"
  mkdir -p "$dossier"
  adb shell am force-stop $ESSAI
  adb shell "run-as $ESSAI rm -rf files/duo files/captures"
  rm -rf $COMMUN; mkdir -p $COMMUN
  adb logcat -c
  if [ "$tel" = ami ]; then echo "ami $scene num=1 adresse=10.0.2.2 lent=5 $plus" | ecrire groupe.txt; else echo "hote $scene num=1 lent=5 $plus" | ecrire groupe.txt; fi
  relais &
  local relai=$!
  XDG_DATA_HOME=/tmp/duo_donnees_$1_$3 timeout 1500 godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 640x288 --max-fps 15 res://tests/duo.tscn -- \
    role=$ordi num=1 commun=$COMMUN scene=$scene dossier=$PWD/$dossier/ordinateur lent=5 $plus $([ "$ordi" = ami ] && echo adresse=127.0.0.1) > "$dossier/ordinateur.txt" 2>&1 &
  local pc=$!
  lancer $ESSAI
  local fini=non
  for i in $(seq 1 150); do
    sleep 8
    if adb logcat -d | grep -q "PARCOURS_FINI"; then fini=oui; break; fi
    if partie; then break; fi
  done
  if [ "$fini" != oui ]; then
    # de quoi comprendre sans télécharger les captures : la mémoire, la fin des deux journaux, la première erreur en entier
    note "mémoire de la machine : $(free -m | awk '/Mem/ {print $3 " Mo pris sur " $2}') ; charge $(cut -d' ' -f1-3 /proc/loadavg)"
    adb logcat -d | grep -iE "lowmemorykiller|am_kill|am_crash|Fatal signal|ANR in" | grep -i "$ESSAI\|lowmemory" | tail -5
    adb logcat -d | grep -oE "\[(hote|ami)1\].*" | tail -8
    grep -aE "^\[(hote|ami)1\]" "$dossier/ordinateur.txt" | tail -8
    grep -a -A4 -m1 "SCRIPT ERROR" "$dossier/ordinateur.txt"
  fi
  wait $pc
  touch $COMMUN/.stop
  wait $relai
  adb logcat -d > "$dossier/logcat.txt"
  adb exec-out run-as $ESSAI tar -cf - files/captures > /tmp/captures.tar 2>/dev/null && tar -xf /tmp/captures.tar -C "$dossier" --strip-components=2
  { grep -oE "\[(hote|ami)1\].*" "$dossier/logcat.txt"; grep -oE "^\[(hote|ami)1\].*" "$dossier/ordinateur.txt"; } | tee "$dossier/parcours.txt" | grep -E "ECHEC|RESULTAT" | tee -a $OUT/appareil.txt
  grep -h "liaison :" "$dossier/parcours.txt" | tee -a $OUT/appareil.txt
  [ "$fini" = oui ] || rate "le duo n'est pas allé au bout"
  grep -q "ECHEC" "$dossier/parcours.txt" && rate "$(grep -c "ECHEC" "$dossier/parcours.txt") échec(s) avec Android $tel"
  controler "$dossier/logcat.txt"
  grep -E "$FAUTES" "$dossier/ordinateur.txt" | head -5
}

# Le vrai serveur des rencontres. Fermé, ou arrivé au bout de sa journée gratuite, il n'empêche pas une nouvelle version : le
# jeu se passe de lui. Ouvert, il doit marcher.
internet() {
  local ville accueil essai ici en_ligne
  ville=$(python3 -I -c 'import json; print(json.load(open("data/serveur.json"))["ville"])')
  if [ -z "$ville" ]; then note "rencontres par internet : pas encore de serveur"; return; fi
  accueil=$(echo "$ville" | sed 's|^ws|http|; s|/ville$|/|')
  if ! curl -fsS --retry 3 --max-time 20 "$accueil" | grep -q '"ouvert":true'; then
    note "rencontres par internet : serveur fermé ou absent, pas d'essai"
    return
  fi
  note "--- le serveur des rencontres : $accueil"
  # avant sa mise en ligne, une nouvelle version parle encore au serveur d'avant : elle doit s'en contenter, mais il ne connaît pas ses nouveautés.
  # Les essais complets du nouveau serveur se font sur une copie, puis en ligne, quand serveur.yml l'installe
  ici=$(grep -oE 'EDITION = [0-9]+' serveur/src/index.js | grep -oE '[0-9]+')
  en_ligne=$(curl -fsS --retry 3 --max-time 20 "$accueil" | grep -oE '"edition":[0-9]+' | grep -oE '[0-9]+')
  if [ "${en_ligne:-0}" -lt "${ici:-0}" ]; then
    note "le serveur en ligne est celui de la version d'avant (${en_ligne:-sans numéro}, ici $ici)"
  else
  for essai in 1 2; do
    timeout 300 node serveur/essai/essai.mjs "${ville%/ville}" > /tmp/serveur.txt 2>&1
    tail -8 /tmp/serveur.txt | cut -c1-300 | tee -a $OUT/appareil.txt
    grep -q "^RELAIS .*echecs=0" /tmp/serveur.txt && break
  done
  grep -q "^RELAIS .*echecs=0" /tmp/serveur.txt || rate "le serveur des rencontres ne répond pas comme prévu"
  fi
  # une ville à part : personne ne croise nos deux joueurs d'essai
  duo ami hote rencontre "relais=$ville salle=$((9000 + ${GITHUB_RUN_NUMBER:-0} % 900))"
}

case $GROUPE in
  histoire) vraie_appli; parcours ;;
  reseau)
    adb install -r build/essai.apk | tail -1
    adb logcat -G 8M
    # l'émulateur est derrière un petit routeur : on lui ouvre la porte du jeu
    adb shell svc wifi disable
    sleep 5
    note "porte du jeu : $(adb emu redir add udp:47556:47556 | tr -d '\r' | tail -1)"
    duo hote ami base
    # au tour de l'ordinateur d'ouvrir son île : il lui faut sa porte
    adb emu redir del udp:47556 | tr -d '\r' | tail -1
    duo ami hote base
    duo ami hote atelier
    internet ;;
  *) parcours ;;
esac
note "bilan : $RATES problème(s)"
ls -la $OUT
exit $((RATES > 0))
