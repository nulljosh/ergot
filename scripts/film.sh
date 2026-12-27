#!/bin/sh
# The app film and stills on the landing page, drawn by the app's own views with live statuses (macos/Tests/Shots.swift).
# Usage: scripts/film.sh <work folder>
set -e
cd "$(dirname "$0")/.."; root=$PWD; w=$1; mkdir -p "$w/shots" "$w/film"; rm -f "$w"/film/*.png
(cd macos && xcodegen -q && TEST_RUNNER_SHOT="$w/shots" TEST_RUNNER_FILM="$w/film" TEST_RUNNER_CATALOG="$root/ledger/discoveries.json" \
  TEST_RUNNER_LEDGER="$root/ledger/ledger.json" xcodebuild test -project Ergot.xcodeproj -scheme Ergot -destination platform=macOS \
  -only-testing:ErgotTests/ErgotTests/testShot > "$w/film.log" 2>&1) || { tail -30 "$w/film.log"; exit 1; }
python3 - "$w/film" <<'P'
import glob, os, sys
out = []
for f in sorted(glob.glob(sys.argv[1] + '/*.png')):
    out += ["file '%s'" % f, 'duration %.3f' % (int(os.path.basename(f)[4:-4]) / 1000)]
open(sys.argv[1] + '/list.txt', 'w').write('\n'.join(out + [out[-2]]) + '\n')
P
ffmpeg -v error -y -f concat -safe 0 -i "$w/film/list.txt" -vf "scale=-2:1110:flags=lanczos,pad=1680:1110:(ow-iw)/2:0:color=0x04192e,fps=30,format=yuv420p" \
  -c:v libx264 -crf 24 -preset slow -movflags +faststart -an landing/app.mp4
for p in shots/wide:app film/002-2400:app-medicine shots/collatz:app-try; do
  python3 -c "import sys; from PIL import Image; Image.open(sys.argv[1]).convert('RGB').resize((1680, int(1680 * Image.open(sys.argv[1]).height / Image.open(sys.argv[1]).width))).crop((0, 0, 1680, 1110)).save(sys.argv[2], quality=86)" "$w/${p%%:*}.png" "landing/${p#*:}.webp"
done
