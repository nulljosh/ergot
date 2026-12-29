#!/bin/sh
# iPhone and iPad App Store pictures: walks the app (macos/UITests/Tour.swift) on the largest simulators.
# Usage: sh scripts/store-pictures.sh <output folder>. Look the pictures over before using any.
set -eu
out=${1:?usage: sh scripts/store-pictures.sh <output folder>}
mkdir -p "$out"
out=$(cd "$out" && pwd)
cd "$(dirname "$0")/../macos"
xcodegen generate
for kind in iPhone iPad; do
  id=$(xcrun simctl list devices available -j | python3 -I -c '
import json, re, sys
kind = sys.argv[1]
def fits(n):
    return n.startswith(kind) and (n.endswith("Pro Max") if kind == "iPhone" else "13-inch" in n)
found = [([int(x) for x in re.findall(r"\d+", k.split("iOS-")[1])], d["name"], d["udid"])
         for k, v in json.load(sys.stdin)["devices"].items() if "iOS-" in k for d in v if fits(d["name"])]
if not found:
    sys.exit("No large " + kind + " simulator. Add one in Xcode.")
print(max(found)[2])
' "$kind")
  TEST_RUNNER_SHOTS="$out/$kind" xcodebuild test -quiet -scheme ErgotiOS -destination "platform=iOS Simulator,id=$id" -derivedDataPath build CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM=
  # the store takes no transparency, and JPEG has none
  for f in "$out/$kind"/*.png; do
    sips -s format jpeg "$f" --out "${f%.png}.jpg" >/dev/null
    rm "$f"
  done
done
