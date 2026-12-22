#!/bin/bash
# Lance le jeu sur l'émulateur Android de GitHub : d'abord la vraie APK, puis le parcours automatique.
# Un écran vide, une erreur graphique ou une étape ratée font échouer l'essai.
OUT=captures-emulateur
VRAI=com.delfynsmagie.ile.prototype
ESSAI=com.delfynsmagie.ile.essai
FAUTES="linking failed|SHADER ERROR|shader failed to compile|SCRIPT ERROR|FATAL EXCEPTION|Fatal signal"
RATES=0
mkdir -p $OUT
note() { echo "$1" | tee -a $OUT/appareil.txt; }
rate() { note "RATÉ : $1"; RATES=$((RATES + 1)); }

adb wait-for-device
adb shell wm size 720x1600
adb shell wm density 280
adb shell settings put system screen_off_timeout 1800000
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global hide_error_dialogs 1
note "$(adb shell getprop ro.product.cpu.abilist)"
note "Android $(adb shell getprop ro.build.version.release)"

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

# attend un écran riche : un écran uni ou le chargement donnent une image bien plus légère
attendre_image() { # nom, poids minimal en octets, durée maximale en secondes
  local debut=$SECONDS
  while [ $((SECONDS - debut)) -lt "$3" ]; do
    photo "$1"
    if [ "$(stat -c%s "$OUT/$1.png")" -gt "$2" ]; then note "$1 : affiché après $((SECONDS - debut)) s"; return 0; fi
    sleep 4
  done
  rate "$1 : rien ne s'affiche après $3 s"
  return 1
}

echo "== La vraie application"
adb install -r build/island-crossing.apk | tail -1 | tee -a $OUT/appareil.txt
adb logcat -G 8M
adb logcat -c
lancer $VRAI
photo vraie_1_chargement
attendre_image vraie_2_titre 700000 420
# un vrai toucher sur « Nouvelle partie »
adb shell input tap 425 558
sleep 12
attendre_image vraie_3_creation 400000 90
# quitter le jeu, puis y revenir : rien ne doit être perdu
adb shell input keyevent KEYCODE_HOME
sleep 6
photo vraie_4_accueil_android
ouvrir $VRAI
sleep 10
attendre_image vraie_5_retour_dans_le_jeu 400000 90
PID=$(adb shell pidof $VRAI)
[ -n "$PID" ] || rate "la vraie application s'est fermée"
adb shell dumpsys meminfo $VRAI | grep -E "TOTAL PSS|Native Heap|Graphics" | head -4 | tee -a $OUT/appareil.txt
adb logcat -d > $OUT/logcat_vraie_appli.txt
adb shell am force-stop $VRAI

echo "== Le parcours automatique"
adb install -r build/essai.apk | tail -1
adb logcat -c
lancer $ESSAI
FINI=non
for i in $(seq 1 330); do
  sleep 10
  if adb logcat -d | grep -q "PARCOURS_FINI"; then FINI=oui; break; fi
  if [ -z "$(adb shell pidof $ESSAI)" ]; then note "l'application d'essai s'est fermée"; break; fi
done
photo dernier_ecran
adb logcat -d > $OUT/logcat_essai.txt
adb exec-out run-as $ESSAI tar -cf - files/captures > /tmp/captures.tar 2>/dev/null && tar -xf /tmp/captures.tar -C $OUT --strip-components=2
grep -oE "\[parcours\].*" $OUT/logcat_essai.txt | tee $OUT/parcours.txt | grep -E "ECHEC|RESULTAT|DEMARRAGE|FINI" || true
[ "$FINI" = oui ] || rate "le parcours n'est pas allé au bout"
grep -q "ECHEC" $OUT/parcours.txt && rate "$(grep -c "ECHEC" $OUT/parcours.txt) échec(s) dans le parcours"

for f in vraie_appli essai; do
  grep -oE "OpenGL API.*" $OUT/logcat_$f.txt | tail -1 | cut -c1-160 | tee -a $OUT/appareil.txt
  N=$(grep -E "godot|AndroidRuntime|DEBUG|libc" $OUT/logcat_$f.txt | grep -cE "$FAUTES")
  [ "$N" = 0 ] || rate "$N erreur(s) du moteur dans logcat_$f.txt"
done
note "bilan : $RATES problème(s)"
ls -la $OUT
exit $((RATES > 0))
