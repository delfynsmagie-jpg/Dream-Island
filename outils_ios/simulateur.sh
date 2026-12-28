#!/bin/bash
# simulateur.sh site essai projet : sur un Mac avec Xcode, joue au site dans le Safari d'un iPhone virtuel, puis à l'application.
# Images, journaux et mémoire utilisée dans captures-iphone/.
SITE=$1; ESSAI=$2; PROJET=$3; OUT=$PWD/captures-iphone; mkdir -p "$OUT"
python3 outils_web/serveur_essai.py "$SITE" 8124 "$OUT/journal_site.txt" &
python3 outils_web/serveur_essai.py "$ESSAI" 8125 "$OUT/journal.txt" &
xcodebuild -version | tee "$OUT/appareil.txt"
xcrun simctl list devices available | grep -E "iPhone|iOS" | tee -a "$OUT/appareil.txt"
ID=$(xcrun simctl list devices available | grep -E "iPhone 1[5-9]e? \(" | tail -1 | grep -oE "[0-9A-F-]{36}")
[ -z "$ID" ] && ID=$(xcrun simctl list devices available | grep iPhone | tail -1 | grep -oE "[0-9A-F-]{36}")
echo "choisi : $ID" | tee -a "$OUT/appareil.txt"
xcrun simctl boot "$ID"; xcrun simctl bootstatus "$ID" -b | tail -2
open -a Simulator --args -CurrentDeviceUDID "$ID"; sleep 20
photo() { xcrun simctl io "$ID" screenshot --type=jpeg "$OUT/$1.jpg" > /dev/null 2>&1; }
photo 00_accueil

# --- l'application d'abord : c'est elle qui dit si l'IPA démarre
xcodebuild -project "$PROJET/LivingLands.xcodeproj" -scheme LivingLands -configuration Debug -sdk iphonesimulator -destination "id=$ID" -derivedDataPath /tmp/dd ARCHS=arm64 ONLY_ACTIVE_ARCH=YES CODE_SIGNING_ALLOWED=NO build > "$OUT/xcode.txt" 2>&1
grep -E "error:|BUILD" "$OUT/xcode.txt" | head -20
APP=$(find /tmp/dd/Build/Products -maxdepth 2 -name "*.app" | head -1)
if [ -n "$APP" ]; then
	xcrun simctl install "$ID" "$APP"
	(xcrun simctl launch --console-pty "$ID" com.delfynsmagie.ile.prototype > "$OUT/journal_app.txt" 2>&1 &)
	for k in $(seq 1 ${TOURS_APP:-60}); do
		sleep 15; photo "$(printf 'app%03d' $((k * 15)))"
		grep -q PARCOURS_FINI "$OUT/journal_app.txt" 2>/dev/null && break
	done
	grep -E "RESULTAT|ECHEC|rror" "$OUT/journal_app.txt" | head -40
	xcrun simctl terminate "$ID" com.delfynsmagie.ile.prototype
fi
tail -c 200000 "$OUT/xcode.txt" > "$OUT/x" && mv "$OUT/x" "$OUT/xcode.txt"

# --- puis le site, tel qu'un joueur le découvre
memoire() { echo "$1 s : $(ps axo rss,comm | grep -E "WebKit.WebContent|WebKit.GPU" | awk '{printf "%s %d Mo  ", $2, $1/1024}' | sed 's|/[^ ]*/||g')" >> "$OUT/memoire.txt"; }
xcrun simctl openurl "$ID" "http://localhost:8124/"; sleep 25; photo 01_page
osascript -e 'tell application "Simulator" to activate' -e 'delay 1' -e 'tell application "System Events" to tell process "Simulator" to click menu item "Rotate Left" of menu "Device" of menu bar 1' 2>&1 | tee -a "$OUT/appareil.txt"
sleep 6; photo 02_page_couchee
xcrun simctl openurl "$ID" "http://localhost:8125/?essai=${ETAPES:-etapes=titre,version,creation,rencontre,marche,camera,ramassage,debut,maison,dressing}"
for k in $(seq 1 ${TOURS:-60}); do
	sleep 15; photo "$(printf 'site%03d' $((k * 15)))"; memoire $((k * 15))
	grep -q PARCOURS_FINI "$OUT/journal.txt" 2>/dev/null && break
done
grep -E "RESULTAT|ECHEC|rror" "$OUT/journal.txt" | head -40
tail -5 "$OUT/memoire.txt"
xcrun simctl shutdown "$ID"; kill %1 %2; true
