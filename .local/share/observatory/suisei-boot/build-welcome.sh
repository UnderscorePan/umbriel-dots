#!/usr/bin/env bash
# Builds the welcome clip from art/: the band slides in, the comet glides across. Everything eases out.
cd "$(dirname "$0")"
e() { echo "(1-pow(1-clip((t-$1)/$2,0,1),4))"; }
ffmpeg -v error -y -loop 1 -framerate 60 -i art/wbg.png -loop 1 -framerate 60 -i art/wcomet.png -loop 1 -framerate 60 -i art/wband.png -filter_complex \
"[0]format=gbrp[b];[1]format=gbrap[c];[2]format=gbrap[w];[b][c]overlay=x='2000-1100*$(e 0.15 2.4)-60*t':y=0:format=gbrp:eval=frame[a];[a][w]overlay=x='-2560*(1-$(e 0.3 0.9))':y=0:format=gbrp:eval=frame,fade=t=in:d=0.3:color=0x01030a,fade=t=out:st=3.7:d=0.35:color=0x01030a,format=yuv420p10le" \
-t 4.2 -r 60 -c:v libx265 -preset fast -crf 14 -x265-params log-level=error:keyint=60 -color_range tv -colorspace bt709 -color_primaries bt709 -color_trc bt709 welcome/welcome.mkv
ls -la welcome
