#!/bin/bash
set -x; cd "$(dirname "$0")"; R=$PWD/../out; mkdir -p $R; S=$PWD/../site
adb wait-for-device; adb shell getprop ro.build.version.release | tee $R/android.txt; adb shell dumpsys package com.android.chrome | grep versionName | head -1 | tee -a $R/android.txt
adb shell 'echo "chrome --disable-fre --no-default-browser-check --no-first-run --disable-features=PrivacySandboxSettings4" > /data/local/tmp/chrome-command-line'; adb shell am set-debug-app --persistent com.android.chrome
adb shell settings put global window_animation_scale 1; adb root >/dev/null 2>&1; adb wait-for-device; adb reverse tcp:8820 tcp:8820
(python3 $S/server.py 8820 0.12 $R/android-server.log &) ; sleep 1
OPEN(){ adb shell am start -a android.intent.action.VIEW -d "$1" com.android.chrome; }
L(){ adb shell input keyevent 3; sleep 1; adb shell am force-stop com.android.chrome; [ -n "$4" ] && adb shell am force-stop $4; sleep 2
 XY=$(python3 ui.py where "$3"); [ -z "$XY" ] && { echo "NOT OPENED $1: no icon" | tee -a $R/android.txt; return; }
 adb shell screenrecord --time-limit 9 --bit-rate 16000000 --size 720x1600 /sdcard/v.mp4 & sleep 1; adb shell input tap $XY; sleep 9.5; wait %% 2>/dev/null; sleep 1; adb pull /sdcard/v.mp4 $R/v.mp4 >/dev/null 2>&1; python3 ../analyze.py $R/v.mp4 "$1" ${2:-/tmp/x.jpg} all 2>/dev/null | tee -a $R/android.txt; }
adb shell cmd uimode night no
echo old > $S/MODE; OPEN http://localhost:8820/pro/; sleep 20; python3 ui.py hush; OPEN http://localhost:8820/pro/; sleep 15; adb exec-out screencap -p > $R/android-0.png; python3 ui.py add 5 | tee -a $R/android.txt; adb shell input keyevent 3; sleep 2; adb exec-out screencap -p > $R/android-added.png
L "Android, light, old page 1" $R/android-a1.jpg "Dark Test"; L "Android, light, old page 2" $R/android-a2.jpg "Dark Test"
echo new-pic > $S/MODE; L "Android, light, SAME ICON, first opening after the fix" $R/android-b0.jpg "Dark Test"
L "Android, light, SAME ICON, after the fix 1" $R/android-b1.jpg "Dark Test"; L "Android, light, SAME ICON, after the fix 2" $R/android-b2.jpg "Dark Test"
adb shell cmd uimode night yes; L "Android, dark, SAME ICON, after the fix" $R/android-c1.jpg "Dark Test"; adb shell cmd uimode night no
# the live address, as a real installed app: numbers only
adb shell am force-stop com.android.chrome; sleep 2; OPEN "$LIVE"; sleep 30; adb exec-out screencap -p > $R/live-0.png; python3 ui.py add 25 | tee -a $R/android.txt; P=$(adb shell pm list packages | grep webapk | head -1 | cut -d: -f2 | tr -d '\r'); echo "installed as an app: ${P:-no, a home screen icon}" | tee -a $R/android.txt
for i in 1 2 3; do L "Android, light, live address $i" "$R/live-$i.jpg" "$LIVENAME" $P; done
rm -f $R/v.mp4
