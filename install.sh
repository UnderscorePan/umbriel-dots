#!/usr/bin/env bash
# Puts these dotfiles on this PC. Asks for no password and does not touch the boot files.
#   ./install.sh            install; replaced files are saved first
#   ./install.sh --laptop   the same, with the laptop changes even if no battery is found
#   ./install.sh undo       put the saved files back
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"; repo=$PWD
saved="$HOME/.local/share/umbriel-dots-saved"
case "${1:-}" in
undo)
  last=$(ls -1 "$saved" 2>/dev/null | tail -1); [ -n "$last" ] || { echo "Nothing to undo."; exit 1; }
  while read -r f; do rm -f "$HOME/$f"; done < "$saved/$last/new"
  if [ -d "$saved/$last/old" ]; then cp -a "$saved/$last/old/." "$HOME/"; fi
  systemctl --user disable hoshiyomi-welcome.service observatory-umbriel-env.service >/dev/null 2>&1 || true
  while read -r f; do rmdir -p --ignore-fail-on-non-empty "$HOME/$(dirname "$f")" 2>/dev/null || true; done < "$saved/$last/new"
  rm -r "${saved:?}/$last"; echo "Your files from before $last are back."; exit ;;
''|--laptop) ;;
*) sed -n '2,5s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac

if pgrep -u "$(id -u)" -x noctalia >/dev/null && [ -z "${FORCE:-}" ]; then
  echo "Noctalia is running and would write over the new settings. Log in to another desktop or a text console (Ctrl+Alt+F3) and run this there."; exit 1; fi

laptop=; [ "${1:-}" = --laptop ] && laptop=1
compgen -G '/sys/class/power_supply/BAT*' >/dev/null && laptop=1

# ---- packages: only shown, never installed from here
need=(umbriel xdg-desktop-portal-umbriel noctalia noctalia-greeter luciole kitty fish fastfetch mpv jq python-pillow capitaine-cursors
  inter-font ttf-jetbrains-mono noto-fonts noto-fonts-cjk wl-clipboard grim slurp wf-recorder)
[ -n "$laptop" ] || need+=(ddcutil xorg-xrdb)
mapfile -t missing < <(pacman -T "${need[@]}" 2>/dev/null || true)
if [ ${#missing[@]} -gt 0 ]; then printf 'Install these first, then run this again:\n\n  sudo pacman -S --needed %s\n\n' "${missing[*]}"; exit 1; fi

# ---- get the files ready in a scratch folder, changed for this PC
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cp -r .config .local "$t/"
grep -rlI '\$HOME' "$t/.config/umbriel" "$t/.local/state" | while read -r f; do sed -i "s#\$HOME#$HOME#g" "$f"; done
u="$t/.config/umbriel"
if [ -n "$laptop" ]; then
  # One screen with all five desktops. Size and scale are left to Umbriel; change them with the Umbriel Displays plugin.
  panel=${PANEL:-$(for d in /sys/class/drm/card*-eDP-*; do [ -e "$d" ] && basename "$d" | sed 's/^card[0-9]*-//'; done | head -1 || true)}
  printf '[output."%s"]\nworkspaces = ["1", "2", "3", "4", "5"]\nworkspace_axis = "horizontal"\n' "${panel:-eDP-1}" > "$u/outputs.toml"
  sed -i '/^xwayland_primary_output/d; /Xft.dpi/d; /^\[input.tablet\]/,/^$/d; /^# ---- Screens:/d' "$u/config.toml"
  # battery on the bar
  sed -i '/^\[widget.battery\]/,/^$/s/enabled = false/enabled = true/; s/"network", "bluetooth", "notifications"/"battery", &/' "$t/.local/state/noctalia/settings.toml"
  sed -i '/enable_ddcutil/s/true.*/false # laptop screens do not need it/' "$t/.config/noctalia/config.toml"
fi
# forcing NVIDIA on a laptop with two graphics chips breaks video and some games
if [ -n "$laptop" ] || [ ! -e /proc/driver/nvidia/version ]; then sed -i '/^LIBVA_DRIVER_NAME/d; /^__GLX_VENDOR_LIBRARY_NAME/d' "$u/config.toml"; fi

# ---- save what is there, then copy
b="$saved/$(date +%Y-%m-%d_%H-%M-%S)"; mkdir -p "$b"; : > "$b/new"
keep() { if [ -e "$HOME/$1" ]; then install -d "$b/old/$(dirname "$1")"; cp -a "$HOME/$1" "$b/old/$1"; else echo "$1" >> "$b/new"; fi; }
(cd "$t" && find . -type f -printf '%P\n') > "$t.list"
while read -r f; do keep "$f"; install -D -m"$(stat -c %a "$t/$f")" "$t/$f" "$HOME/$f"; done < "$t.list"; rm "$t.list"
line='test -f ~/.config/fish/comet-greeting.fish; and source ~/.config/fish/comet-greeting.fish # umbriel-dots'
if ! grep -qE 'comet-greeting.fish|__comet_recolour' "$HOME/.config/fish/config.fish" 2>/dev/null; then
  keep .config/fish/config.fish; printf '\n%s\n' "$line" >> "$HOME/.config/fish/config.fish"; fi
systemctl --user daemon-reload 2>/dev/null || true
systemctl --user enable hoshiyomi-welcome.service observatory-umbriel-env.service 2>/dev/null || echo "Could not turn on the welcome. After logging in run: systemctl --user enable hoshiyomi-welcome.service"

cat <<M

Done${laptop:+, with the laptop changes}. Pick Umbriel on the login screen.
Then, in Noctalia's Settings:
  - Plugins: install Umbriel Displays, Umbriel Keybinds, Umbriel Settings, Media Lyrics, Wallhaven, Screen Toolkit (and Discord Voice Controls, Translator if you want them)
  - pick a wallpaper; the colours follow it
  - set your town for the weather
To go back: $repo/install.sh undo
The boot menu, loading screen and login screen are separate, see the README.
M
