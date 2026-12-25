#!/bin/bash
set -x; PS4='+ $(date +%T) '; cd "$(dirname "$0")"; W=$PWD; R=$W/out; mkdir -p $R /tmp/shots /tmp/cert; chmod 777 /tmp/shots
sudo xcode-select -s "$(ls -d /Applications/Xcode_26*.app | sort -V | tail -1)" ; xcodebuild -version
cat > /tmp/cert/x.cnf <<X
[req]
distinguished_name=d
[d]
[ca]
basicConstraints=critical,CA:TRUE
keyUsage=critical,keyCertSign,cRLSign
subjectKeyIdentifier=hash
[srv]
subjectAltName=DNS:www.phonetest.test,DNS:phonetest.test
extendedKeyUsage=serverAuth
basicConstraints=CA:FALSE
X
(cd /tmp/cert; openssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out ca.crt -days 300 -subj "/CN=Phone Test Root" -config x.cnf -extensions ca; openssl req -newkey rsa:2048 -nodes -keyout s.key -out s.csr -subj "/CN=www.phonetest.test" -config x.cnf; openssl x509 -req -in s.csr -CA ca.crt -CAkey ca.key -CAcreateserial -out s.crt -days 300 -sha256 -extfile x.cnf -extensions srv) 2>/dev/null; ls /tmp/cert
echo "127.0.0.1 www.phonetest.test phonetest.test" | sudo tee -a /etc/hosts; UPS(){ sudo -b nohup $(which python3) $W/site/server.py /tmp/cert $R/server.log >/tmp/srv.log 2>&1; sleep 2; }; DOWN(){ sudo pkill -f site/server.py; sleep 1; }; touch $R/server.log; chmod 666 $R/server.log; UPS; curl -sk https://www.phonetest.test/pro/ | head -c 80
npm ci 2>&1 | tail -2; npm run sync 2>&1 | tail -12
D="generic/platform=iOS Simulator"; xcodebuild -project ios/App/App.xcodeproj -scheme App -configuration Debug -destination "$D" -derivedDataPath dd CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=NO build > $R/build.log 2>&1; B=$?; grep -E "error:|warning: .*App/|BUILD" $R/build.log | sort -u | head -40 | tee $R/build.txt; [ $B = 0 ] || { tail -60 $R/build.log; exit 1; }
xcodebuild -project ios/App/App.xcodeproj -scheme App -configuration Release -destination "generic/platform=iOS" -derivedDataPath ddr CODE_SIGNING_ALLOWED=NO build > $R/release.log 2>&1; grep -E "error:|BUILD" $R/release.log | sort -u | sed 's/^/release for a real phone: /' | tee -a $R/build.txt; A=$(find dd/Build/Products -name "*.app" -maxdepth 2 | head -1); du -sh "$A" ddr/Build/Products/*/*.app | tee -a $R/build.txt; plutil -p "$A/Info.plist" | grep -E "Device|Orient|Minimum|XcodeBuild" ; ls "$A" | head -30
xcrun simctl list runtimes | tail -5; RT=$(xcrun simctl list runtimes -j | python3 -c "import json,sys;r=[x for x in json.load(sys.stdin)['runtimes'] if x['isAvailable'] and x['platform']=='iOS'];r.sort(key=lambda x:[int(n) for n in x['version'].split('.')]);print(r[-1]['identifier'])")
U=$(xcrun simctl create T "iPhone 17" $RT) || U=$(xcrun simctl create T "iPhone 16" $RT); echo "PHONE $RT $(sw_vers -productVersion) $(uname -m)" | tee $R/ios.txt; xcrun simctl boot $U; xcrun simctl bootstatus $U -b >/dev/null; xcrun simctl keychain $U add-root-cert /tmp/cert/ca.crt; xcrun simctl install $U "$A"
xcodegen generate -q && xcodebuild build-for-testing -project T.xcodeproj -scheme T -destination "id=$U" -derivedDataPath ddt -quiet 2>&1 | tail -5
T(){ xcodebuild test-without-building -project T.xcodeproj -scheme T -destination "id=$U" -derivedDataPath ddt -only-testing:UITests/UITests/$1 > $R/t-$1.log 2>&1; grep -E "^(CHECK|PING|SHARE|SIZE|SIDEWAYS|LONG|BIG|ASKED|CAMERA|AWAY|LEAVE)|error:|crash" $R/t-$1.log | sed 's/^CHECK //' | tee -a $R/ios.txt; cp /tmp/shots/*.png $R/ 2>/dev/null; }
FILM(){ xcrun simctl terminate $U test.phone.app 2>/dev/null; sleep 1; xcrun simctl io $U recordVideo --codec h264 --force $R/v.mov >/dev/null 2>&1 & V=$!; sleep 3; T testOpen; kill -INT $V; wait $V; python3 white.py $R/v.mov "$1" "$R/open-$2.jpg" | tee -a $R/ios.txt | python3 /tmp/verdict.py | tee -a $R/ios.txt; }
BACK(){ xcrun simctl terminate $U test.phone.app 2>/dev/null; sleep 1; rm -f /tmp/shots/throw; (for n in $(seq 200); do [ -f /tmp/shots/throw ] && { pkill -f WebKit.WebContent; echo "page thrown away: $?" >> $R/ios.txt; rm -f /tmp/shots/throw; break; }; sleep .5; done) & xcrun simctl io $U recordVideo --codec h264 --force $R/v.mov >/dev/null 2>&1 & V=$!; sleep 3; T $1; kill -INT $V; wait $V; python3 white.py $R/v.mov "$2" "$R/open-$3.jpg" back | tee -a $R/ios.txt | python3 /tmp/verdict.py | tee -a $R/ios.txt; }
cat > /tmp/verdict.py <<'V'
# a white screen is a fail, said out loud: a 98.7% white moment sat unnoticed in the numbers once
import re,sys
for l in sys.stdin:
    m=re.match(r'RESULT (.+?): (.*)',l)
    if not m: continue
    n,r=m.groups(); g=lambda k:float((re.search(k+r' ([\d.]+)%',r) or [0,-1])[1])
    if 'NOT SEEN' in r: print(f'FAIL {n}: never white  [not seen]'); continue
    good=g('frame between')<=max(g('home screen is'),g('come back to'))+20 if 'frame between' in r else g('frame of all')<45 and g('app is up')<6
    print(('ok   ' if good else 'FAIL ')+n+': never white'+('' if good else '  ['+r.strip()+']'))
V
xcrun simctl ui $U appearance light; FILM "warming up" w0; FILM "light, first" light1; FILM "light, again" light2; xcrun simctl ui $U appearance dark; FILM "dark" dark; BACK testAgain "dark, coming back" back-dark; BACK testThrown "dark, coming back after the phone threw the page away" thrown-dark; xcrun simctl ui $U appearance light; BACK testAgain "light, coming back" back-light; BACK testThrown "light, coming back after the phone threw the page away" thrown-light
xcrun simctl spawn $U log show --style compact --last 12m --predicate 'process == "splashboardd" OR (process == "SpringBoard" AND eventMessage CONTAINS[c] "launch image") OR eventMessage CONTAINS[c] "UILaunchScreen"' 2>/dev/null | grep -iE 'phone.app|error|fail' | tail -40 > $R/splash.log
T testInside; T testCalendar; T testReader; C=$(xcrun simctl get_app_container $U test.phone.app data)/Library/Caches/out; ls -la $C/*.pdf | awk '{print "PDF made by the phone:",$5,"bytes"}' | tee -a $R/ios.txt; cp $C/*.pdf $R/; T testPing; T testPingAgain; T testPingAgain; T testPingAgain; T testLong
T testLeave; N=$(ls $C 2>/dev/null | wc -l | tr -d ' '); [ "$N" = 0 ] && echo "ok   her files have gone from the app" | tee -a $R/ios.txt || echo "FAIL her files have gone from the app  [$(ls $C | head -5 | tr '\n' ' ')]" | tee -a $R/ios.txt
xcrun simctl ui $U content_size accessibility-extra-extra-extra-large; T testBigText; xcrun simctl ui $U content_size large
DOWN; xcrun simctl uninstall $U test.phone.app; xcrun simctl install $U "$A"; FILM "no internet, very first opening" offline; T testOffline; UPS; T testBackOnline
mkdir -p $R/first; mv $R/*.png $R/first/; rm -f /tmp/shots/*.png; xcrun simctl shutdown $U; U0=$U; U=$(xcrun simctl create S "iPhone SE (3rd generation)" $RT) && xcrun simctl boot $U && xcrun simctl bootstatus $U -b >/dev/null && xcrun simctl keychain $U add-root-cert /tmp/cert/ca.crt && xcrun simctl install $U "$A" && { echo "A LITTLE IPHONE" | tee -a $R/ios.txt; sleep 20; T testInside; T testCalendar; }; U=$U0
P=~/Library/Developer/CoreSimulator/Devices/$U/data; find $P/Media/DCIM -type f | xargs ls -la | tee -a $R/ios.txt; ls ~/Library/Logs/DiagnosticReports 2>/dev/null | grep -iE "^App" | tee -a $R/ios.txt; echo "crash reports of the app: $(ls ~/Library/Logs/DiagnosticReports 2>/dev/null | grep -ciE '^App')" | tee -a $R/ios.txt
rm -f $R/v.mov; tail -c 60000 $R/build.log > $R/b && mv $R/b $R/build.log; tail -c 20000 $R/release.log > $R/b && mv $R/b $R/release.log; for f in $R/t-*.log; do tail -c 60000 $f > $R/b && mv $R/b $f; done; grep -c "^ok" $R/ios.txt; grep "^FAIL" $R/ios.txt
