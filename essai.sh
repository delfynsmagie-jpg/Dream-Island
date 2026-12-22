#!/bin/bash
# lance la version d'essai et photographie l'écran réel
S=sortie/$1; mkdir -p $S
E=$ANDROID_HOME/emulator/emulator
$E -help-gpu > $S/aide_gpu.txt 2>&1
P=com.delfynsmagie.ile.essai
adb shell wm size 720x1600; adb shell wm density 280
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global hide_error_dialogs 1
sleep 45
adb install -r build/essai.apk | tail -1
adb logcat -G 8M; adb logcat -c
adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
for i in 1 2 3 4 5 6 7 8 9 10; do sleep 12; adb exec-out screencap -p > $S/ecran_$(printf %03d $((i*12))).png; done
adb logcat -d > $S/logcat.txt
adb exec-out run-as $P tar -cf - files/captures > /tmp/c.tar 2>/dev/null && tar -xf /tmp/c.tar -C $S --strip-components=2
grep -E "OpenGL API" $S/logcat.txt | tail -1 | sed 's/.*godot *: //' > $S/bilan.txt
echo "erreurs de liaison : $(grep -c 'linking failed' $S/logcat.txt)" >> $S/bilan.txt
grep -oE "\[parcours\].*" $S/logcat.txt | grep -E "DEMARRAGE|photo|ECHEC" | head -20 >> $S/bilan.txt
cat $S/bilan.txt
true
