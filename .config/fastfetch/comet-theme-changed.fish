#!/usr/bin/env fish
# Run by Noctalia's "On Colors Changed" and "On Theme Mode Changed" hooks: redraw the comet, then tell open terminals.
set -l dir (path dirname (path resolve (status filename)))
for i in (seq 20) # the terminal's theme file can land a moment after the hook
    test ~/.config/kitty/themes/noctalia.conf -nt $dir/comet.kitty; and break
    sleep 0.1
end
sleep 0.2
$dir/comet-render.py; and set -U comet_theme (date +%s%N)
