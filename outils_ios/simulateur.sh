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
	# un petit iPhone : sans carte graphique, chaque point de l'écran compte
	PROJET=$2; NOM="iPhone SE"; ID=
	for v in 26-2 26-1 26-0 18-6 18-5; do
		ID=$(xcrun simctl create petit com.apple.CoreSimulator.SimDeviceType.iPhone-SE-3rd-generation com.apple.CoreSimulator.SimRuntime.iOS-$v 2>/dev/null) && { NOM="iPhone SE iOS-$v"; break; }
	done
	[ -z "$ID" ] && read -r ID NOM <<< "$(appareil 26 18)"
	echo "application sur : $NOM ($ID)" | tee -a "$OUT/appareil.txt"
	if [ "$(uname -m)" = arm64 ]; then /usr/bin/pgrep -q oahd || softwareupdate --install-rosetta --agree-to-license; xcrun simctl boot "$ID" --arch=x86_64 2>&1 | tee -a "$OUT/appareil.txt"; else xcrun simctl boot "$ID"; fi
	xcrun simctl bootstatus "$ID" -b | tail -1; sleep 15; photo 00_accueil
	xcodebuild -project "$PROJET/LivingLands.xcodeproj" -scheme LivingLands -configuration Debug -sdk iphonesimulator -destination "generic/platform=iOS Simulator" -derivedDataPath /tmp/dd ARCHS=x86_64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO build > /tmp/xcode.txt 2>&1
	grep -vE "ignoring file" /tmp/xcode.txt | tail -c 60000 > "$OUT/xcode.txt"; grep -E "error:|BUILD|Undefined" "$OUT/xcode.txt" | head -20
	APP=$(find /tmp/dd/Build/Products -maxdepth 2 -name "*.app" | head -1)
	if [ -n "$APP" ] && grep -q "BUILD SUCCEEDED" "$OUT/xcode.txt"; then
		xcrun simctl install "$ID" "$APP" 2>&1 | tee -a "$OUT/appareil.txt"
		(xcrun simctl launch --console-pty "$ID" com.delfynsmagie.ile.prototype > "$OUT/journal_app.txt" 2>&1 &)
		LA=$(xcrun simctl get_app_container "$ID" com.delfynsmagie.ile.prototype data)/Documents
		for k in $(seq 1 ${TOURS_APP:-130}); do
			sleep 30; photo "$(printf 'app%04d' $((k * 30)))"
			cp "$LA/journal.txt" "$OUT/parcours_app.txt" 2>/dev/null
			grep -q PARCOURS_FINI "$OUT/parcours_app.txt" 2>/dev/null && break
			xcrun simctl spawn "$ID" launchctl list 2>/dev/null | grep -q "com.delfynsmagie.ile.prototype" || { echo "l'application s'est arrêtée"; break; }
		done
		cp -r "$LA/captures" "$OUT/captures_app" 2>/dev/null
		grep -E "RESULTAT|ECHEC" "$OUT/parcours_app.txt" | head -40
		xcrun simctl spawn "$ID" log show --last 16m --style compact --predicate 'process == "LivingLands"' 2>/dev/null | tail -200 | cut -c1-300 > "$OUT/systeme_app.txt"
	fi
	xcrun simctl shutdown "$ID"; plantages; exit 0
fi

# --- le site, dans le Safari du Mac : le même moteur que sur iPhone, avec une vraie carte graphique (celle de l'iPhone virtuel ne sait
# pas afficher un cube en trois dimensions). D'abord morceau par morceau, puis le jeu.
SITE=$2; ESSAI=$3
python3 outils_web/serveur_essai.py "$ESSAI" 8125 "$OUT/journal.txt" &
defaults read /Applications/Safari.app/Contents/Info CFBundleShortVersionString | sed 's/^/Safari /' | tee -a "$OUT/appareil.txt"
system_profiler SPDisplaysDataType 2>/dev/null | head -20 | tee -a "$OUT/appareil.txt"
ecran() { screencapture -x -t jpg "$OUT/$1.jpg" 2>/dev/null; }
memoire() { echo "$1 : $(ps axo rss,args | grep -E "WebKit.(WebContent|GPU)" | grep -v grep | awk '{n=split($2,a,"/"); printf "%s %d Mo  ", a[n], $1/1024}')" >> "$OUT/memoire.txt"; }
visite() { # nom, demande, tours de quinze secondes au plus, mot de la fin
	echo "=== $1 : $2" | tee -a "$OUT/journal.txt"
	open -a Safari "http://localhost:8125/?essai=$2"; sleep 5
	osascript -e 'tell application "Finder" to set b to bounds of window of desktop' -e 'tell application "Safari" to set bounds of front window to b' 2>&1 | tee -a "$OUT/appareil.txt"
	for k in $(seq 1 $3); do
		sleep 15; ecran "$(printf '%s%03d' $1 $((k * 15)))"; memoire "$1 $((k * 15)) s"
		tail -n +$(grep -n "=== $1" "$OUT/journal.txt" | tail -1 | cut -d: -f1) "$OUT/journal.txt" | grep -qE "$4|IMAGE PERDUE" && { sleep 5; break; }
	done
	osascript -e 'tell application "Safari" to quit' 2>/dev/null; sleep 4
}
# d'abord la page telle qu'elle sera publiée, photographiée par Safari lui-même
sudo safaridriver --enable 2>&1 | tail -1
python3 outils_web/serveur_essai.py "$SITE" 8126 "$OUT/journal_site.txt" &
python3 outils_ios/safari_perte.py "$OUT" "enligne=https://delfynsmagie-jpg.github.io/Dream-Island/" "neuf=http://127.0.0.1:8126/" "encore=http://127.0.0.1:8126/" 2>&1 | tee "$OUT/vue.txt"
kill %2 2>/dev/null
if [ -n "$VUE_SEULE" ]; then plantages; kill %1; exit 0; fi
visite palier "palier=1" 20 PALIERS_FINIS
visite jeu "${ETAPES:-etapes=titre,version,creation,rencontre,marche,camera,ramassage,debut,maison,dressing}" ${TOURS:-80} PARCOURS_FINI
grep -E "RESULTAT|ECHEC|rror|IMAGE|===" "$OUT/journal.txt" | head -60
plantages
kill %1; true
