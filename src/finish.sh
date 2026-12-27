#!/bin/bash
# Mux the native 10-bit picture and make a lighter AVC viewing copy.
set -euo pipefail
mkdir -p deliverables submission/stills
master="deliverables/A-Journey-Home-V2-4K.mov"
view="deliverables/A-Journey-Home-V2-HD.mp4"
python3 - <<'PY'
import csv
cuts=list(csv.reader(open("src/timeline.csv")))
cuts[-1:-1]=[['197','','A Journey Home'],['203','','Dedication'],['210','','Image credits']]
with open('build/chapters.ffmeta','w') as f:
    print(';FFMETADATA1','title=13.8 Billion Years — A Journey Home','comment=An artistic visualization. Time and distance are compressed. Image credits in film.',sep='\n',file=f)
    for (s,_,title), (e,*_) in zip(cuts,cuts[1:]):
        print('[CHAPTER]','TIMEBASE=1/1000',f'START={int(s)*1000}',f'END={int(e)*1000}',f'title={title}',sep='\n',file=f)
PY
ffmpeg -v error -y -i build/picture.mp4 -i build/mix.wav -f ffmetadata -i build/chapters.ffmeta \
 -map 0:v -map 1:a -map_metadata 2 -map_chapters 2 -metadata:s:a language=eng \
 -c:v copy -tag:v hvc1 -bsf:v hevc_metadata=colour_primaries=1:transfer_characteristics=1:matrix_coefficients=1 \
 -color_primaries bt709 -color_trc bt709 -colorspace bt709 -c:a pcm_s24le -movflags +faststart+write_colr "$master"
ffmpeg -v error -y -hwaccel videotoolbox -i "$master" -map 0:v:0 -map 0:a:0 -map_metadata 0 -map_chapters 0 \
 -vf 'scale=1920:800:flags=lanczos:in_color_matrix=bt709:out_color_matrix=bt709,format=yuv420p' \
 -c:v libx264 -preset fast -crf 15 -profile:v high -g 48 -color_primaries bt709 -color_trc bt709 -colorspace bt709 \
 -c:a aac -b:a 320k -movflags +faststart "$view"
for f in 36-Spiral 46-Gravity 64-Nursery 87-Sun 116-Mars 130-Jupiter 146-Rings 183-Earthrise 194-Home; do
  ffmpeg -loglevel error -y -ss "${f%-*}" -i "$master" -frames:v 1 -q:v 1 -vf 'scale=in_color_matrix=bt709:out_color_matrix=bt601:out_range=full' "submission/stills/$f.jpg"
done
