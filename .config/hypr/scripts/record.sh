#!/usr/bin/env bash
# record.sh: drag a box to record it, run again to stop. Saves to Videos/Screencasts.
# record.sh WxH+X+Y records that area without asking.
set -euo pipefail
state="$XDG_RUNTIME_DIR/observatory-record"
exec 9>"$state.lock"
if ! flock -n 9; then # already picking or recording. The recorder holds this lock for as long as it runs
    pid=$(cat "$state.pid" 2>/dev/null) || exit 0
    [ "$(cat "/proc/$pid/comm" 2>/dev/null)" != gpu-screen-reco ] || kill -INT "$pid"
    exit 0
fi
rm -f "$state.pid"
area=${1:-$(slurp -b 070b1c99 -c e8c872 -w 1 -f '%wx%h+%x+%y')} || exit 0
IFS='x+' read -r w h _ <<< "$area"
[ "$w" -ge 16 ] && [ "$h" -ge 16 ] || exit 0 # a click, not a box

dir="$(xdg-user-dir VIDEOS 2>/dev/null || echo "$HOME/Videos")/Screencasts"
mkdir -p "$dir"
file="$dir/$(date +%Y-%m-%d_%H-%M-%S).mp4"
gpu-screen-recorder -w region -region "$area" -f 60 -k h264 -a default_output -cursor yes -o "$file" 2>"$state.log" &
echo $! > "$state.pid"
sleep 0.5
! kill -0 $! 2>/dev/null || notify-send -t 2000 "Recording" "Press Super + Shift + R to stop"
wait $! || true
if [ -s "$file" ]; then notify-send "Recording saved" "$(basename "$file")"
else notify-send -u critical "Recording failed" "$(grep -m1 -i error "$state.log" || tail -n 1 "$state.log")"; fi
