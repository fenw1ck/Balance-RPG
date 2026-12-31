#!/bin/bash
# The measured garment check (owner, 28 Dec 2026): renders the people named, shaded and as an identification image
# (each garment one flat colour), then counts dark pixels and gaps on each garment's front.
#   bash tools/run_garment_check.sh "Name|Name"
set -e
G=~/godot/Godot_v4.7.2-stable_linux.x86_64
rm -rf /tmp/gc_shaded /tmp/gc_id; mkdir -p /tmp/gc_check
PORTRAITS_BG=ff00ff PORTRAITS_OUT=/tmp/gc_shaded PORTRAITS_NAMES="$1" timeout 600 xvfb-run -a $G --path . --rendering-driver opengl3 --resolution 600x900 -s tools/portraits.gd >/dev/null 2>&1
PORTRAITS_ID=1 PORTRAITS_OUT=/tmp/gc_id PORTRAITS_NAMES="$1" timeout 600 xvfb-run -a $G --path . --rendering-driver opengl3 --resolution 600x900 -s tools/portraits.gd >/dev/null 2>&1
rm -rf /tmp/gc_shade; PORTRAITS_ID=2 PORTRAITS_OUT=/tmp/gc_shade PORTRAITS_NAMES="$1" timeout 600 xvfb-run -a $G --path . --rendering-driver opengl3 --resolution 600x900 -s tools/portraits.gd >/dev/null 2>&1
rm -rf /tmp/gc_layers; PORTRAITS_ID=3 PORTRAITS_OUT=/tmp/gc_layers PORTRAITS_NAMES="$1" timeout 600 xvfb-run -a $G --path . --rendering-driver opengl3 --resolution 600x900 -s tools/portraits.gd >/dev/null 2>&1
python3 tools/garment_check.py /tmp/gc_shaded /tmp/gc_id "$1" /tmp/gc_check /tmp/gc_shade /tmp/gc_layers
