#!/bin/bash
# Runs the simulator library in SpringBoard and photographs each step: run.sh <runtime id> <output folder>
set -uo pipefail
rt=$1 out=$2; mkdir -p "$out"; rm -f ~/Library/Logs/DiagnosticReports/SpringBoard*
type=$(xcrun simctl list runtimes -j | jq -r --arg rt "$rt" '.runtimes[]|select(.identifier==$rt)|.supportedDeviceTypes|map(select(.productFamily=="iPhone"))|((map(select(.name=="iPhone 14"))+.)[0].identifier)')
echo "$rt on $type" | tee "$out/run.txt"
dev=$(xcrun simctl create p18 "$type" "$rt") || exit 0
sim() { xcrun simctl spawn "$dev" "$@"; }
shot() { xcrun simctl io "$dev" screenshot "$out/$1.png" 2>/dev/null; }
xcrun simctl boot "$dev"; xcrun simctl bootstatus "$dev" -b | tail -1
sim "$PWD/out/dump" $(cat tools/sim/classes.txt) > "$out/classes.txt" 2>&1
sleep 10; shot 0-native
sim launchctl setenv P18_ROOT "$PWD/layout"
sim launchctl setenv DYLD_INSERT_LIBRARIES "$PWD/out/p18.dylib"
sim launchctl kickstart -k user/foreground/com.apple.SpringBoard || sim launchctl stop com.apple.SpringBoard
sleep 40; shot 1-home
n=2; for step in edit text0 text1 text2 text3 menu close panel light dark dump tint dump large dump close page dump; do
  sim notifyutil -p p18.$step; sleep 8; [[ $step == dump || $step == close ]] || shot $n-$step; n=$((n+1))
done
sim log show --last 20m --style compact --predicate 'process == "SpringBoard" AND (eventMessage CONTAINS "P18" OR eventMessage CONTAINS "Palette18" OR eventMessage CONTAINS "Terminating app" OR eventMessage CONTAINS "unrecognized selector")' > "$out/log.txt"
sleep 5; mv out/crash.txt "$out/" 2>/dev/null
for f in $(ls -t ~/Library/Logs/DiagnosticReports/SpringBoard* 2>/dev/null | head -1); do head -c 60000 "$f" > "$out/crash-$(basename "$f").txt"; done
tail -5 "$out/log.txt"; ls "$out"
xcrun simctl delete "$dev"
