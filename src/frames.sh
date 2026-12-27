#!/bin/bash
set -euo pipefail
height=${1:-400}
start=${2:-24}
limit=${3:-5232}
step=${4:-120}
path=${5:-review/frame}
build/render "$height" "$start" "$limit" "$step" | ffmpeg -v error -f rawvideo -s "$((height*12/5))x$height" -pix_fmt p010le -colorspace bt709 -r 24 -i - -vf 'scale=in_color_matrix=bt709:out_color_matrix=bt601:out_range=full' -q:v 2 -y "$path%03d.jpg"
