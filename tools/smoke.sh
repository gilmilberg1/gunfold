#!/bin/bash
# smoke.sh : what the emulator does (called by .github/workflows/smoke.yml). official-x86: the game plays by itself. small-arm64: the game as it is published,
# with its countries: fetched over https, a line that breaks, a phone without a connection, a full one; and the published file over the one before it.
D=android/smoke/$KIND; mkdir -p $D; P=com.gunfold.game; F=/data/data/$P/files; O=$D/countries.txt; : > $O
start(){ adb logcat -c; adb shell am start -W -n $P/com.godot.game.GodotAppLauncher > /dev/null; }
stop(){ adb shell am force-stop $P; sleep 1; }
shot(){ adb exec-out screencap -p > $D/$1.png; }
say(){ echo "$1" | tee -a $O; }
heard(){ for i in $(seq $2); do adb logcat -d | grep -a "$1" | tail -1 | sed 's/.*godot *: //' | grep . && return; sleep 1; done; echo "nothing within $2 s"; }          # what the game says, within so many seconds
net(){ adb shell svc wifi $1; adb shell svc data $1; sleep ${2:-4}; }
save(){ printf '[land]\nbritain=10\nfrance=10\nitaly=%s\nczechia=%s\nat="%s"\n[coins]\nhold=777\n' $1 $2 $3 > /tmp/a.cfg; adb push /tmp/a.cfg /data/local/tmp/a.cfg > /dev/null
  adb shell "cp /data/local/tmp/a.cfg $F/arcade.cfg; chown \$(stat -c %u:%g $F) $F/arcade.cfg; restorecon $F/arcade.cfg; chmod 660 $F/arcade.cfg"; }
drop(){ adb shell "find $F/countries -type f -exec rm {} +"; }
play(){ adb shell input tap 360 1250; sleep 5; [ -n "$1" ] && shot $1; adb shell input tap 360 1360; sleep ${2:-20}; }
adb install -r out/test.apk && sleep 25; start
if [ $KIND = official-x86 ]; then
  for i in 1 2; do sleep 25; shot $i; done
else
  sleep 40; shot 1; stop; adb root; sleep 5; adb wait-for-device
  if ! git log -1 --format=%B | grep -q '\[published\]'; then          # with that word in the message only the published file is looked at
  save 4 0 italy; start; say "update with progress in Italy: $(heard 'PACK rome' 150)"; sleep 3; shot 2; play globe; shot rome; stop
  drop; net disable; net enable 8; start; for i in $(seq 60); do adb shell "ls $F/countries" | grep -q part && break; sleep .3; done; net disable 1; say "line lost midway: $(heard 'PACK rome failed' 150)"; adb shell ls -l $F/countries >> $O; adb shell input tap 360 1250; sleep 5; shot lost
  net enable 10; adb shell input tap 360 1360; say "and once more: $(heard 'PACK rome here' 120)"; stop
  net disable; start; sleep 25; play; shot offline; say "without a connection: $(adb logcat -d | grep -ac 'PACK') lines about fetching"; stop; net enable 8
  drop; K=$(adb shell df -k /data | tail -1 | awk '{print $4}'); adb shell fallocate -l $(( (K - 22000) * 1024 )) /data/local/tmp/fill >> $O 2>&1; adb shell df -h /data | tail -1 >> $O; start; say "full phone: $(heard 'PACK rome' 60)"; shot full; stop; adb shell rm /data/local/tmp/fill
  save 10 2 czechia; start; say "Prague: $(heard 'PACK prague' 150)"; play; sleep 15; shot prague
  fi
fi
adb shell dumpsys media.audio_flinger | grep -iE 'Output thread|Total writes|Total frames|Standby|active|Tracks of' | head -30 > $D/audio.txt; adb logcat -d | grep HEARD | tail -5 >> $D/audio.txt
adb logcat -d | grep -iE "godot|gunfold|AndroidRuntime|DEBUG  |gles|egl|opengl" | tail -400 > $D/log.txt; tail -60 out/emu.log > $D/emu.txt
if [ $KIND = small-arm64 ]; then          # and the published file itself: does it install over the version before it, with his progress, and open?
  L=$(gh release list --limit 20 --json tagName -q 'reverse|.[].tagName' | grep '^v' | tail -2); adb uninstall $P; : > $D/published.txt; N=0
  for v in $L; do gh release download $v -p Gunfold.apk -O out/$v.apk; echo "$v: $(adb install -r out/$v.apk 2>&1 | tail -1)" | tee -a $D/published.txt; start; sleep 30; adb logcat -d | grep -a "godot .*PACK" | sed "s/.*godot *: //" >> $D/published.txt; stop; N=$((N+1)); [ $N = 1 ] && save 4 0 italy; done
  adb shell dumpsys package $P | grep -m1 versionName | tee -a $D/published.txt; start; echo "countries: $(heard 'PACK rome' 100)" | tee -a $D/published.txt; sleep 10; shot published
fi
exit 0
