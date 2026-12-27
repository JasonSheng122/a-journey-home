#!/bin/bash
# Render picture only by default. Supply three local stems to finish both editions.
set -euo pipefail
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
unset DRAFT
for executable in clang++ ffmpeg; do command -v "$executable" >/dev/null; done
bash src/compile.sh
if [[ ! -f assets/sound/score.wav && ! -f assets/sound/foley.wav && ! -f assets/sound/corona.wav ]]; then
  echo "Rendering silent picture to build/picture.mp4"
  bash src/picture.sh
  exit 0
fi
for stem in score foley corona; do
  [[ -f "assets/sound/$stem.wav" ]] || { echo "Missing assets/sound/$stem.wav" >&2; exit 1; }
done
command -v ffprobe >/dev/null
python3 -c 'import numpy'
if [[ -f deliverables/A-Journey-Home-V2-4K.mov || -f deliverables/A-Journey-Home-V2-HD.mp4 ]]; then
  previous="build/prior-$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$previous"
  for edition in deliverables/A-Journey-Home*; do
    cp -c "$edition" "$previous/" || cp "$edition" "$previous/"
  done
fi
python3 src/mix.py
bash src/picture.sh
bash src/finish.sh
python3 src/check.py
