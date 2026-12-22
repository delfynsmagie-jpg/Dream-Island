#!/bin/bash
# Lance le jeu sur l'émulateur Android de GitHub : d'abord la vraie APK, puis le parcours automatique.
OUT=captures-emulateur
VRAI=com.delfynsmagie.dreamisland.prototype
ESSAI=com.delfynsmagie.dreamisland.essai
mkdir -p $OUT
adb wait-for-device
adb shell wm size 720x1600
adb shell wm density 280
adb shell settings put system screen_off_timeout 1800000
adb shell getprop ro.product.cpu.abilist | tee $OUT/appareil.txt
adb shell getprop ro.build.version.release | tee -a $OUT/appareil.txt

echo "== La vraie application"
adb install -r build/dream-island.apk | tee -a $OUT/appareil.txt
adb logcat -c
adb shell monkey -p $VRAI -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
for i in 1 2 3 4 5 6; do
  sleep 20
  adb exec-out screencap -p > $OUT/vraie_appli_$((i * 20))s.png
done
PID=$(adb shell pidof $VRAI)
echo "processus de la vraie application : ${PID:-ABSENT}" | tee -a $OUT/appareil.txt
adb logcat -d > $OUT/logcat_vraie_appli.txt
adb shell dumpsys meminfo $VRAI | grep -E "TOTAL PSS|Native Heap|Graphics" | tee -a $OUT/appareil.txt
adb shell am force-stop $VRAI

echo "== Le parcours automatique"
adb install -r build/essai.apk | tail -1
adb logcat -c
adb logcat -G 8M
adb shell monkey -p $ESSAI -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
FINI=non
for i in $(seq 1 330); do
  sleep 10
  if adb logcat -d | grep -q "PARCOURS_FINI"; then FINI=oui; break; fi
  if [ $i -gt 6 ] && [ -z "$(adb shell pidof $ESSAI)" ]; then echo "l'application s'est fermée"; break; fi
done
adb exec-out screencap -p > $OUT/dernier_ecran.png
adb logcat -d > $OUT/logcat_essai.txt
adb exec-out run-as $ESSAI tar -cf - files/captures > /tmp/captures.tar 2>/dev/null && tar -xf /tmp/captures.tar -C $OUT --strip-components=2
grep -oE "\[parcours\].*" $OUT/logcat_essai.txt | tee $OUT/parcours.txt | grep -E "ECHEC|RESULTAT|DEMARRAGE|FINI" || true
echo "parcours terminé : $FINI"
ls $OUT
[ -n "$PID" ] && [ "$FINI" = oui ] && ! grep -q "ECHEC" $OUT/parcours.txt
