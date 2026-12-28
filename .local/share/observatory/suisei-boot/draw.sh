#!/usr/bin/env bash
# Redraws the boot artwork from boot-art.html into art/.
cd "$(dirname "$0")"; T=$(mktemp -d)
for n in ${@:-gb pb up down comet bits login wbg wcomet wband}; do timeout 40 chromium --headless --no-sandbox --user-data-dir=$T/$n --hide-scrollbars --force-device-scale-factor=1 --default-background-color=00000000 --window-size=2560,1440 --virtual-time-budget=4000 --screenshot=$PWD/art/$n.png "file://$PWD/boot-art.html#$n" >/dev/null 2>&1 & done; wait; rm -r "$T"
