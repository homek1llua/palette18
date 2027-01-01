#!/bin/bash
# Builds the tweak plus tools/sim/drive.m as a simulator library: build.sh <logos.pl> <output.dylib>
set -euo pipefail
cd "$(dirname "$0")/../.."
logos=$1 out=$2 obj=$(mktemp -d)
sdk=$(xcrun --sdk iphonesimulator --show-sdk-path)
common=(-target "$(uname -m)-apple-ios15.0-simulator" -isysroot "$sdk" -O1 -Wno-everything)
# The simulator SDK hides the Mach service initializer that Theos SDKs expose.
sed 's/API_UNAVAILABLE(ios, watchos, tvos)//' "$sdk/System/Library/Frameworks/Foundation.framework/Headers/NSXPCConnection.h" > "$obj/NSXPCConnection.h"
cat > "$obj/overlay.yaml" <<YAML
{"version": 0, "case-sensitive": "false", "roots": [{"type": "file",
 "name": "$sdk/System/Library/Frameworks/Foundation.framework/Headers/NSXPCConnection.h",
 "external-contents": "$obj/NSXPCConnection.h"}]}
YAML
common+=(-ivfsoverlay "$obj/overlay.yaml")
objects=() failed=0
for source in $(sed -n '/^Palette18_FILES/,/[^\\]$/p' Makefile | grep -oE 'src/[^ ]+') tools/sim/drive.m; do
  input=$source
  if [[ $source == *.x ]]; then
    input=${source%.x}.sim.m # beside the source, so its relative imports resolve
    perl "$logos" -c generator=internal "$source" > "$input"
  fi
  flags=(-fobjc-arc)
  [[ $source == *.cpp ]] && flags=(-std=c++17 -ffp-contract=off)
  [[ $source == *.mm ]] && flags=(-std=c++17 -fobjc-arc)
  object="$obj/$(echo "$source" | tr / _).o"
  clang "${common[@]}" "${flags[@]}" -c "$input" -o "$object" || failed=1
  [[ $source == *.x ]] && rm -f "$input"
  objects+=("$object")
done
[[ $failed == 0 ]]
clang++ "${common[@]}" -dynamiclib "${objects[@]}" -o "$out" -undefined dynamic_lookup \
  -framework UIKit -framework QuartzCore -framework CoreImage -framework CoreGraphics -framework ImageIO -framework Metal
codesign -f -s - "$out"
