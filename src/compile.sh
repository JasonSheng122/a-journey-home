#!/bin/bash
set -eu
mkdir -p build review deliverables
clang++ -std=c++17 -fobjc-arc -O3 -framework Foundation -framework Metal -framework CoreGraphics -framework CoreText -framework ImageIO src/main.mm -o build/render
