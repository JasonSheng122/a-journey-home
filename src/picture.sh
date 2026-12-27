#!/bin/bash
set -euo pipefail
height=${1:-1600}
name=${2:-build/picture.mp4}
first=${3:-0}
limit=${4:-5232}
rate=${5:-48000k}
build/render "$height" "$first" "$limit" 1 | ffmpeg -hide_banner -loglevel error -y -f rawvideo -s "$((height*12/5))x$height" -pix_fmt p010le -colorspace bt709 -r 24 -i - -c:v hevc_videotoolbox -pix_fmt p010le -profile:v main10 -tag:v hvc1 -b:v "$rate" -g 48 -color_range tv -colorspace bt709 -color_trc bt709 -color_primaries bt709 -movflags +faststart "$name"
