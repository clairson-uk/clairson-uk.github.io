#!/bin/bash
# an icon is added while the page is the OLD one, then the page is fixed. The icon is never touched again.
set -x; PS4='+ $(date +%T) '; cd "$(dirname "$0")"; R=$PWD/../out; mkdir -p $R; S=$PWD/../site
xcrun simctl list runtimes | tail -8; xcrun simctl list devicetypes | grep -i "iphone 1[67]" | tail -6
RT=$(xcrun simctl list runtimes -j | python3 -c "import json,sys;r=[x for x in json.load(sys.stdin)['runtimes'] if x['isAvailable'] and x['platform']=='iOS'];r.sort(key=lambda x:[int(n) for n in x['version'].split('.')]);print(r[-1]['identifier'])")
U=$(xcrun simctl create T "iPhone 17" $RT) || U=$(xcrun simctl create T "iPhone 16" $RT); echo "RUNTIME $RT $U" | tee -a $R/ios.txt
xcrun simctl boot $U; xcrun simctl bootstatus $U -b >/dev/null
(python3 $S/server.py 8820 0.12 $R/ios-server.log &) ; sleep 1
xcodegen generate -q && xcodebuild build-for-testing -project T.xcodeproj -scheme T -destination "id=$U" -derivedDataPath dd -quiet 2>&1 | tail -5
T(){ xcodebuild test-without-building -project T.xcodeproj -scheme T -destination "id=$U" -derivedDataPath dd -only-testing:UITests/UITests/$1 2>&1 | grep -vE "^\s*(t =|Test|$)" > $R/ios-$1.log; grep -E "FOUND|ICON|error:|failed" $R/ios-$1.log | tail -12; }
KILL(){ ps ax | grep "$U\|CoreSimulator" | grep -iE "webapp|Web\.app|WebKit" | grep -v grep | awk '{print $1}' | xargs kill -9 2>/dev/null; sleep 2; }
L(){ KILL; xcrun simctl io $U recordVideo --codec h264 --force $R/v.mov >/dev/null 2>&1 & V=$!; sleep 2; T testLaunch; kill -INT $V; wait $V; python3 ../analyze.py $R/v.mov "$1" "$R/ios-$2.jpg" all | tee -a $R/ios.txt; }
ADD(){ xcrun simctl openurl $U http://localhost:8820/pro/; sleep 12; T testAdd; xcrun simctl io $U screenshot $R/ios-added-$1.png >/dev/null 2>&1; }
xcrun simctl ui $U appearance light
echo old > $S/MODE; xcrun simctl openurl $U http://localhost:8820/pro/; sleep 25; ADD old
L "iPhone, light, old page 1" a1; L "iPhone, light, old page 2" a2; L "iPhone, light, old page 3" a3
echo new-pic > $S/MODE; L "iPhone, light, SAME ICON, first opening after the fix" b0
L "iPhone, light, SAME ICON, after the fix 1" b1; L "iPhone, light, SAME ICON, after the fix 2" b2; L "iPhone, light, SAME ICON, after the fix 3" b3
xcrun simctl ui $U appearance dark; L "iPhone, dark, SAME ICON, after the fix 1" c1; L "iPhone, dark, SAME ICON, after the fix 2" c2
xcrun simctl ui $U appearance light; T testRemove; ADD new; L "iPhone, light, NEW ICON 1" d1; L "iPhone, light, NEW ICON 2" d2
rm -f $R/v.mov; ls -R ~/Library/Developer/CoreSimulator/Devices/$U/data/Library/WebClips 2>/dev/null | head -30 | tee -a $R/ios.txt
for f in ~/Library/Developer/CoreSimulator/Devices/$U/data/Library/WebClips/*/Info.plist; do plutil -p "$f"; done 2>/dev/null | tee -a $R/ios.txt
