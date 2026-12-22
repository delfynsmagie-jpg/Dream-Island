#!/bin/bash
# Lance le jeu sur l'émulateur Android de GitHub : d'abord la vraie APK, puis le parcours automatique.
OUT=captures-emulateur
VRAI=com.delfynsmagie.ile.prototype
ESSAI=com.delfynsmagie.ile.essai
mkdir -p $OUT
adb wait-for-device
adb shell wm size 720x1600
adb shell wm density 280
adb shell settings put system screen_off_timeout 1800000
{
  adb shell getprop ro.product.cpu.abilist
  echo "Android $(adb shell getprop ro.build.version.release)"
} | tee $OUT/appareil.txt

# le système termine son démarrage (réseau, thème) : lancer trop tôt recrée l'application en plein chargement
sleep 60
adb shell am wait-for-broadcast-idle > /dev/null 2>&1 || true

lancer() {
  for essai in 1 2 3; do
    adb shell monkey -p "$1" -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
    sleep 12
    if [ -n "$(adb shell pidof "$1")" ]; then echo "lancement réussi (essai $essai)"; return 0; fi
    echo "lancement interrompu (essai $essai)"
    sleep 15
  done
  return 1
}

photo() { adb exec-out screencap -p > "$OUT/$1.png"; }

echo "== La vraie application"
adb install -r build/island-crossing.apk | tail -1 | tee -a $OUT/appareil.txt
adb logcat -G 8M
adb logcat -c
lancer $VRAI | tee -a $OUT/appareil.txt
for i in 1 2 3 4 5 6; do sleep 20; photo vraie_appli_$((i * 20 + 12))s; done
# un vrai toucher sur « Nouvelle partie »
adb shell input tap 425 558
sleep 25
photo vraie_appli_apres_toucher
PID=$(adb shell pidof $VRAI)
echo "processus de la vraie application : ${PID:-ABSENT}" | tee -a $OUT/appareil.txt
adb shell dumpsys meminfo $VRAI | grep -E "TOTAL PSS|Native Heap|Graphics" | head -4 | tee -a $OUT/appareil.txt
adb logcat -d > $OUT/logcat_vraie_appli.txt
adb shell am force-stop $VRAI

echo "== Le parcours automatique"
adb install -r build/essai.apk | tail -1
adb logcat -c
lancer $ESSAI | tee -a $OUT/appareil.txt
FINI=non
for i in $(seq 1 330); do
  sleep 10
  if adb logcat -d | grep -q "PARCOURS_FINI"; then FINI=oui; break; fi
  if [ -z "$(adb shell pidof $ESSAI)" ]; then echo "l'application s'est fermée"; break; fi
done
photo dernier_ecran
adb logcat -d > $OUT/logcat_essai.txt
adb exec-out run-as $ESSAI tar -cf - files/captures > /tmp/captures.tar 2>/dev/null && tar -xf /tmp/captures.tar -C $OUT --strip-components=2
grep -oE "\[parcours\].*" $OUT/logcat_essai.txt | tee $OUT/parcours.txt | grep -E "ECHEC|RESULTAT|DEMARRAGE|FINI" || true
echo "parcours terminé : $FINI" | tee -a $OUT/appareil.txt
ls $OUT
[ -n "$PID" ] && [ "$FINI" = oui ] && ! grep -q "ECHEC" $OUT/parcours.txt
