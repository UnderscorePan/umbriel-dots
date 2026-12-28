# Animated comet when a terminal opens. config.fish loads this after CachyOS sets its own greeting.
# comet greeting: a moving picture the terminal plays by itself, so you can type right away.
function fish_greeting
    set -l dir ~/.config/fastfetch
    if test "$TERM" = xterm-kitty
        test ~/.config/kitty/themes/noctalia.conf -nt $dir/comet.kitty; and $dir/comet-render.py 2>/dev/null
        test -s $dir/comet.kitty; and cat $dir/comet.kitty; and fastfetch --logo-type file-raw --logo $dir/comet-cells.txt; and return
    end
    fastfetch
end
function __comet_recolour --on-variable comet_theme # set by comet-theme-changed.fish
    status is-interactive; and test "$TERM" = xterm-kitty; and cat ~/.config/fastfetch/comet.kitty
end

