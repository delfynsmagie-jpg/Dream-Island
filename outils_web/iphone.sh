#!/bin/bash
# iphone.sh site essai : ouvre le jeu dans le Safari d'un iPhone virtuel (Mac avec Xcode), le laisse jouer tout seul, et garde
# des images, le journal de la page et la mémoire utilisée. Résultat dans captures-iphone/.
SITE=$1; ESSAI=$2; OUT=$PWD/captures-iphone; mkdir -p "$OUT"
python3 outils_web/serveur_essai.py "$SITE" 8124 "$OUT/journal_site.txt" &
python3 outils_web/serveur_essai.py "$ESSAI" 8125 "$OUT/journal.txt" &
xcodebuild -version | tee "$OUT/appareil.txt"
xcrun simctl list devices available | grep -E "iPhone|iOS" | tee -a "$OUT/appareil.txt"
ID=$(xcrun simctl list devices available | grep -E "iPhone 1[5-9] \(|iPhone 1[5-9]e? \(" | tail -1 | grep -oE "[0-9A-F-]{36}")
[ -z "$ID" ] && ID=$(xcrun simctl list devices available | grep iPhone | tail -1 | grep -oE "[0-9A-F-]{36}")
echo "choisi : $ID" | tee -a "$OUT/appareil.txt"
xcrun simctl boot "$ID"; xcrun simctl bootstatus "$ID" -b | tail -2
open -a Simulator --args -CurrentDeviceUDID "$ID"; sleep 20
photo() { xcrun simctl io "$ID" screenshot --type=jpeg "$OUT/$1.jpg" > /dev/null 2>&1; }
memoire() { echo "$1 s : $(ps axo rss,comm | grep -E "WebKit.WebContent|WebKit.GPU" | awk '{printf "%s %d Mo  ", $2, $1/1024}' | sed 's|/[^ ]*/||g')" >> "$OUT/memoire.txt"; }
photo 00_accueil
# la vraie page, telle qu'un joueur la découvre
xcrun simctl openurl "$ID" "http://localhost:8124/"; sleep 25; photo 01_page
osascript -e 'tell application "Simulator" to activate' -e 'delay 1' -e 'tell application "System Events" to tell process "Simulator" to click menu item "Rotate Left" of menu "Device" of menu bar 1' 2>&1 | tee -a "$OUT/appareil.txt"
sleep 6; photo 02_page_couchee
# puis le jeu qui joue tout seul
xcrun simctl openurl "$ID" "http://localhost:8125/?essai=${ETAPES:-etapes=titre,version,creation,rencontre,marche,camera,ramassage,debut,maison,dressing}"
for k in $(seq 1 ${TOURS:-40}); do
  sleep 15; photo "$(printf 'j%03d' $((k * 15)))"; memoire $((k * 15))
  grep -q PARCOURS_FINI "$OUT/journal.txt" 2>/dev/null && break
done
grep -E "RESULTAT|ECHEC|rror" "$OUT/journal.txt" | head -40
tail -5 "$OUT/memoire.txt"
xcrun simctl shutdown "$ID"; kill %1 %2; true
