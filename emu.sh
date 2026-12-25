#!/bin/bash
# runs once the test phone is up: puts the plain app on it, points its web address at this machine, and tries everything
set -x; cd "$(dirname "$0")"; W=$PWD; R=$W/out; mkdir -p $R
adb root; sleep 3; adb wait-for-device; adb shell getprop ro.build.version.release
printf '127.0.0.1 localhost\n10.0.2.2 www.phonetest.test phonetest.test\n' > /tmp/hosts; adb push /tmp/hosts /data/local/tmp/hosts; adb shell "chmod 644 /data/local/tmp/hosts; chcon u:object_r:system_file:s0 /data/local/tmp/hosts; mount -o bind /data/local/tmp/hosts /system/etc/hosts; cat /system/etc/hosts"
adb install -r out/app.apk; adb install -r out/shrunk.apk
timeout 2700 node phone.mjs out > out/run.log 2>&1; tail -5 out/run.log
adb logcat -d -t 1500 > out/logcat.txt; true
