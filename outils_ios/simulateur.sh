#!/bin/bash
# simulateur.sh app projet | simulateur.sh site dossier dossier_essai : sur un Mac avec Xcode, joue sur un iPhone virtuel à l'application,
# ou au site dans son Safari. Images, journaux, plantages et mémoire utilisée dans captures-iphone/.
QUOI=$1; OUT=$PWD/captures-iphone; mkdir -p "$OUT/plantages"
{ xcodebuild -version; sw_vers; uname -m; sysctl -n machdep.cpu.brand_string hw.memsize; xcrun simctl list runtimes; } | tee "$OUT/appareil.txt"

appareil() { # versions d'iOS acceptées, de la préférée à la moins bonne : identifiant du plus récent iPhone de la première présente
	xcrun simctl list devices available -j | python3 -c '
import json, re, sys
tout = json.load(sys.stdin)["devices"]
for quoi in sys.argv[1:]:
    best = None
    for run, l in tout.items():
        m = re.search(r"iOS-(\d+)-(\d+)", run)
        if not m or m.group(1) != quoi: continue
        for d in l:
            n = re.fullmatch(r"iPhone (\d+)", d["name"])
            if n: best = max(best or (), (int(m.group(2)), int(n.group(1)), d["udid"], d["name"] + " " + run.split(".")[-1]))
    if best:
        print(" ".join(map(str, best[2:]))); break' "$@"
}
photo() { xcrun simctl io "$ID" screenshot --type=jpeg "$OUT/$1.jpg" > /dev/null 2>&1; }
plantages() { # copie ce que le système a noté de grave depuis le début
	find ~/Library/Logs/DiagnosticReports -type f -mmin -90 \( -name "*WebKit*" -o -name "*Living*" -o -name "*WebContent*" -o -name "*GPU*" -o -name "*Safari*" \) -exec cp {} "$OUT/plantages/" \; 2>/dev/null; ls "$OUT/plantages" | head -20; }

if [ "$QUOI" = app ]; then
	# la bibliothèque du moteur pour iPhone virtuel n'existe qu'en x86_64
	PROJET=$2; read -r ID NOM <<< "$(appareil 26 18)"; echo "application sur : $NOM ($ID)" | tee -a "$OUT/appareil.txt"
	if [ "$(uname -m)" = arm64 ]; then /usr/bin/pgrep -q oahd || softwareupdate --install-rosetta --agree-to-license; xcrun simctl boot "$ID" --arch=x86_64 2>&1 | tee -a "$OUT/appareil.txt"; else xcrun simctl boot "$ID"; fi
	xcrun simctl bootstatus "$ID" -b | tail -1; sleep 15; photo 00_accueil
	xcodebuild -project "$PROJET/LivingLands.xcodeproj" -scheme LivingLands -configuration Debug -sdk iphonesimulator -destination "generic/platform=iOS Simulator" -derivedDataPath /tmp/dd ARCHS=x86_64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO build > /tmp/xcode.txt 2>&1
	grep -vE "ignoring file" /tmp/xcode.txt | tail -c 60000 > "$OUT/xcode.txt"; grep -E "error:|BUILD|Undefined" "$OUT/xcode.txt" | head -20
	APP=$(find /tmp/dd/Build/Products -maxdepth 2 -name "*.app" | head -1)
	if [ -n "$APP" ] && grep -q "BUILD SUCCEEDED" "$OUT/xcode.txt"; then
		xcrun simctl install "$ID" "$APP" 2>&1 | tee -a "$OUT/appareil.txt"
		(xcrun simctl launch --console-pty "$ID" com.delfynsmagie.ile.prototype > "$OUT/journal_app.txt" 2>&1 &)
		for k in $(seq 1 ${TOURS_APP:-60}); do
			sleep 15; photo "$(printf 'app%03d' $((k * 15)))"
			grep -q PARCOURS_FINI "$OUT/journal_app.txt" 2>/dev/null && break
			[ $k = 8 ] && [ ! -s "$OUT/journal_app.txt" ] && break
		done
		grep -E "RESULTAT|ECHEC|rror" "$OUT/journal_app.txt" | head -40
		xcrun simctl spawn "$ID" log show --last 16m --style compact --predicate 'process == "LivingLands"' 2>/dev/null | tail -200 | cut -c1-300 > "$OUT/systeme_app.txt"
	fi
	xcrun simctl shutdown "$ID"; plantages; exit 0
fi

# --- le site, dans Safari : d'abord morceau par morceau, puis le jeu au réglage le plus léger, puis tel qu'il s'ouvre
SITE=$2; ESSAI=$3
python3 outils_web/serveur_essai.py "$ESSAI" 8125 "$OUT/journal.txt" &
read -r ID NOM <<< "$(appareil ${IOS:-26 18})"; echo "site sur : $NOM ($ID)" | tee -a "$OUT/appareil.txt"
xcrun simctl boot "$ID"; xcrun simctl bootstatus "$ID" -b | tail -1
open -a Simulator --args -CurrentDeviceUDID "$ID"; sleep 25
osascript -e 'tell application "Simulator" to activate' -e 'delay 1' -e 'tell application "System Events" to tell process "Simulator" to click menu item "Rotate Left" of menu "Device" of menu bar 1' 2>&1 | tee -a "$OUT/appareil.txt"
memoire() { echo "$1 : $(ps axo rss,args | grep -E "WebKit.(WebContent|GPU)" | grep -v grep | awk '{n=split($2,a,"/"); printf "%s %d Mo  ", a[n], $1/1024}')" >> "$OUT/memoire.txt"; }
visite() { # nom, demande, tours de quinze secondes au plus, mot de la fin
	echo "=== $1 : $2" | tee -a "$OUT/journal.txt"
	xcrun simctl openurl "$ID" "http://localhost:8125/?essai=$2"
	for k in $(seq 1 $3); do
		sleep 15; photo "$(printf '%s%03d' $1 $((k * 15)))"; memoire "$1 $((k * 15)) s"
		tail -n +$(grep -n "=== $1" "$OUT/journal.txt" | tail -1 | cut -d: -f1) "$OUT/journal.txt" | grep -qE "$4|IMAGE PERDUE" && { sleep 5; break; }
	done
	xcrun simctl spawn "$ID" log show --last 6m --style compact --predicate '(process CONTAINS "WebKit" OR process == "MobileSafari") AND (messageType == error OR messageType == fault OR eventMessage CONTAINS[c] "context" OR eventMessage CONTAINS[c] "GPU" OR eventMessage CONTAINS[c] "memory" OR eventMessage CONTAINS[c] "terminat")' 2>/dev/null | tail -300 | cut -c1-320 > "$OUT/systeme_$1.txt"
	xcrun simctl terminate "$ID" com.apple.mobilesafari; sleep 3
}
visite palier "palier=1" 16 PALIERS_FINIS
visite leger "qualite=0%20etapes=titre,version" 14 PARCOURS_FINI
visite jeu "${ETAPES:-etapes=titre,version,creation,rencontre,marche,camera,ramassage,debut,maison,dressing}" ${TOURS:-40} PARCOURS_FINI
grep -E "RESULTAT|ECHEC|rror|IMAGE|===" "$OUT/journal.txt" | head -60
plantages
xcrun simctl shutdown "$ID"; kill %1; true
