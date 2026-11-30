#!/bin/zsh
# Builds and runs the WYDUP commercial renderer.
#   ./render.sh stills   -> PNG keyframes in Commercial/stills/
#   ./render.sh video    -> Commercial/WYDUP-commercial-16x9.mp4  (1080p)
#   ./render.sh video4k  -> Commercial/WYDUP-commercial-16x9-4K.mp4  (3840×2160)
set -e
HERE="${0:A:h}"
BUILD="${TMPDIR:-/tmp}/wydup-commercial"
mkdir -p "$BUILD"
# Reuse the exact mascot drawing code from the app.
python3 - "$HERE/../WYDUP/Mascot.swift" "$BUILD/MascotCore.swift" <<'PY'
import sys
s = open(sys.argv[1]).read()
a = s.index('enum MascotShape'); b = s.index('// MARK: - One buddy per interest')
open(sys.argv[2], 'w').write('import SwiftUI\n' + s[a:b])
PY
swiftc -O -parse-as-library -o "$BUILD/commercial" "$BUILD/MascotCore.swift" "$HERE/Commercial.swift"
case "${1:-stills}" in
  stills) mkdir -p "$HERE/stills"; "$BUILD/commercial" stills "$HERE/stills" ;;
  video)  "$BUILD/commercial" video "$HERE/WYDUP-commercial-16x9.mp4" ;;
  video4k) "$BUILD/commercial" video4k "$HERE/WYDUP-commercial-16x9-4K.mp4" ;;
esac
