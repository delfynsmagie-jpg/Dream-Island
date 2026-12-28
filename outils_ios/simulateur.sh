#!/bin/bash
# simulateur.sh site essai projet : sur un Mac avec Xcode, joue à l'application sur un iPhone virtuel, puis au site dans son Safari.
# Images, journaux, plantages et mémoire utilisée dans captures-iphone/.
SITE=$1; ESSAI=$2; PROJET=$3; OUT=$PWD/captures-iphone; mkdir -p "$OUT"
python3 outils_web/serveur_essai.py "$SITE" 8124 "$OUT/journal_site.txt" &
python3 outils_web/serveur_essai.py "$ESSAI" 8125 "$OUT/journal.txt" &
{ xcodebuild -version; sw_vers; uname -m; sysctl -n machdep.cpu.brand_string hw.memsize; } | tee "$OUT/appareil.txt"

appareil() { # version d'iOS (18, 26…) : identifiant du plus récent iPhone de cette famille
	xcrun simctl list devices available -j | python3 -c '
import json, re, sys
quoi, best = sys.argv[1], None
for run, l in json.load(sys.stdin)["devices"].items():
    m = re.search(r"iOS-(\d+)-(\d+)", run)
    if not m or m.group(1) != quoi: continue
    for d in l:
        n = re.fullmatch(r"iPhone (\d+)", d["name"])
        if n: best = max(best or (), (int(m.group(2)), int(n.group(1)), d["udid"], d["name"] + " " + run.split(".")[-1]))
print(" ".join(map(str, best[2:])) if best else "")' "$1"
}
photo() { xcrun simctl io "$ID" screenshot --type=jpeg "$OUT/$1.jpg" > /dev/null 2>&1; }
plantages() { # copie ce que le système a noté de grave depuis le début
	mkdir -p "$OUT/plantages"; find ~/Library/Logs/DiagnosticReports -type f -mmin -90 \( -name "*WebKit*" -o -name "*Living*" -o -name "*WebContent*" -o -name "*GPU*" \) -exec cp {} "$OUT/plantages/" \; 2>/dev/null; ls "$OUT/plantages" | head -20; }

# --- l'application : la bibliothèque du moteur pour iPhone virtuel n'existe qu'en x86_64
if [ -n "$PROJET" ] && [ -d "$PROJET" ]; then
	read -r ID NOM <<< "$(appareil 18)"; echo "application sur : $NOM ($ID)" | tee -a "$OUT/appareil.txt"
	if [ "$(uname -m)" = arm64 ]; then /usr/bin/pgrep -q oahd || softwareupdate --install-rosetta --agree-to-license; xcrun simctl boot "$ID" --arch=x86_64 2>&1 | tee -a "$OUT/appareil.txt"; else xcrun simctl boot "$ID"; fi
	xcrun simctl bootstatus "$ID" -b | tail -1; sleep 15; photo 00_accueil
	xcodebuild -project "$PROJET/LivingLands.xcodeproj" -scheme LivingLands -configuration Debug -sdk iphonesimulator -destination "generic/platform=iOS Simulator" -derivedDataPath /tmp/dd ARCHS=x86_64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO build > /tmp/xcode.txt 2>&1
	grep -vE "ignoring file" /tmp/xcode.txt | tail -c 60000 > "$OUT/xcode.txt"; grep -E "error:|BUILD|Undefined" "$OUT/xcode.txt" | head -20
	APP=$(find /tmp/dd/Build/Products -maxdepth 2 -name "*.app" | head -1)
	if [ -n "$APP" ] && grep -q "BUILD SUCCEEDED" "$OUT/xcode.txt"; then
		xcrun simctl install "$ID" "$APP" 2>&1 | tee -a "$OUT/appareil.txt"
		(xcrun simctl launch --console-pty "$ID" com.delfynsmagie.ile.prototype > "$OUT/journal_app.txt" 2>&1 &)
		for k in $(seq 1 ${TOURS_APP:-48}); do
			sleep 15; photo "$(printf 'app%03d' $((k * 15)))"
			grep -q PARCOURS_FINI "$OUT/journal_app.txt" 2>/dev/null && break
			[ $k = 6 ] && [ ! -s "$OUT/journal_app.txt" ] && break
		done
		grep -E "RESULTAT|ECHEC|rror" "$OUT/journal_app.txt" | head -40
		xcrun simctl spawn "$ID" log show --last 14m --style compact --predicate 'process == "LivingLands"' 2>/dev/null | tail -150 | cut -c1-300 > "$OUT/systeme_app.txt"
	fi
	xcrun simctl shutdown "$ID"
	plantages
fi

# --- le site, dans Safari
read -r ID NOM <<< "$(appareil ${IOS:-26})"; echo "site sur : $NOM ($ID)" | tee -a "$OUT/appareil.txt"
xcrun simctl boot "$ID"; xcrun simctl bootstatus "$ID" -b | tail -1
open -a Simulator --args -CurrentDeviceUDID "$ID"; sleep 25
memoire() { echo "$1 s : $(ps axo rss,args | grep -E "WebKit.(WebContent|GPU)" | grep -v grep | awk '{n=split($2,a,"/"); printf "%s %d Mo  ", a[n], $1/1024}')" >> "$OUT/memoire.txt"; }
xcrun simctl openurl "$ID" "http://localhost:8125/?essai=${ETAPES:-etapes=titre,version,creation,rencontre,marche,camera,ramassage,debut,maison,dressing}"
sleep 8
osascript -e 'tell application "Simulator" to activate' -e 'delay 1' -e 'tell application "System Events" to tell process "Simulator" to click menu item "Rotate Left" of menu "Device" of menu bar 1' 2>&1 | tee -a "$OUT/appareil.txt"
for k in $(seq 1 ${TOURS:-48}); do
	sleep 15; photo "$(printf 'site%03d' $((k * 15)))"; memoire $((k * 15))
	grep -q PARCOURS_FINI "$OUT/journal.txt" 2>/dev/null && break
	[ $k = 12 ] && ! grep -q "parcours" "$OUT/journal.txt" 2>/dev/null && break       # rien au bout de trois minutes : inutile d'attendre
done
grep -E "RESULTAT|ECHEC|rror" "$OUT/journal.txt" | head -40
xcrun simctl spawn "$ID" log show --last 14m --style compact --predicate '(process CONTAINS "WebKit" OR process == "MobileSafari") AND (messageType == error OR messageType == fault OR eventMessage CONTAINS[c] "context" OR eventMessage CONTAINS[c] "memory" OR eventMessage CONTAINS[c] "terminat")' 2>/dev/null | tail -400 | cut -c1-320 > "$OUT/systeme_site.txt"
plantages
tail -3 "$OUT/memoire.txt"
xcrun simctl shutdown "$ID"; kill %1 %2; true
