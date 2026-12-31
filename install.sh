#!/usr/bin/env bash
# Sets up this desktop on this PC: packages, settings, plugins and wallpapers. Does not touch the boot files.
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

ask() { local reply=; [ -t 0 ] && read -rp "$1" reply; printf '%s' "$reply"; }
town=$(ask "Your town for the weather, like 'Tokyo, Japan' (Enter to skip): ")
music=$(ask "Also set up my rmpc music player? [y/N] ")

# ---- packages: pacman shows the list and asks before it installs anything
need=(umbriel xdg-desktop-portal-umbriel noctalia noctalia-greeter luciole kitty fish fastfetch btop zathura zathura-pdf-poppler mpv
  jq curl git python-pillow capitaine-cursors inter-font ttf-jetbrains-mono ttf-meslo-nerd noto-fonts noto-fonts-cjk
  wl-clipboard grim slurp plasma-integration kwallet-pam)
# what the plugins use
need+=(python-tomlkit imagemagick bitwarden-cli tailscale openssh xdg-user-dirs xdg-utils libnotify ffmpeg gpu-screen-recorder wf-recorder
  hyprpicker tesseract tesseract-data-eng zbar qrencode translate-shell)
[ -n "$laptop" ] || need+=(ddcutil xorg-xrdb xorg-xprop)
[[ $music =~ ^[Yy] ]] && need+=(rmpc mpd cava mpd-mpris)
mapfile -t missing < <(pacman -T "${need[@]}" 2>/dev/null || true)
if [ ${#missing[@]} -gt 0 ]; then
  echo "Installing from the Arch and CachyOS repos: ${missing[*]}"
  sudo pacman -Syu --needed "${missing[@]}" || { echo "The packages were not installed, so nothing else was changed."; exit 1; }
fi
if ! command -v zen-browser >/dev/null; then # in CachyOS's repos; on Arch only in the AUR
  echo "Installing Zen Browser."
  if pacman -Si zen-browser-bin >/dev/null 2>&1; then sudo pacman -S --needed zen-browser-bin || true
  elif helper=$(command -v paru || command -v yay); then "$helper" -S --needed zen-browser-bin || true
  else echo "No AUR helper found. Install zen-browser-bin yourself, or change Super + B in ~/.config/umbriel/config.toml."; fi
fi

# ---- get the files ready in a scratch folder, changed for this PC
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cp -r .config .local "$t/"
grep -rlI '\$HOME' "$t/.config/umbriel" "$t/.local/state" | while read -r f; do sed -i "s#\$HOME#$HOME#g" "$f"; done
u="$t/.config/umbriel"
if [ -n "$laptop" ]; then
  # One screen with all six desktops. Size and scale are left to Umbriel; change them with the Umbriel Displays plugin.
  panel=${PANEL:-$(for d in /sys/class/drm/card*-eDP-*; do [ -e "$d" ] && basename "$d" | sed 's/^card[0-9]*-//'; done | head -1 || true)}
  printf '[output."%s"]\nworkspaces = ["1", "2", "3", "4", "5", "6"]\nworkspace_axis = "horizontal"\n' "${panel:-eDP-1}" > "$u/outputs.toml"
  sed -i '/^xwayland_primary_output/d; /Xft.dpi/d; /^\[input.tablet\]/,/^$/d; /^# ---- Screens:/d' "$u/config.toml"
  # battery on the bar
  sed -i '/^\[widget.battery\]/,/^$/s/enabled = false/enabled = true/; s/"network", "bluetooth", "notifications"/"battery", &/' "$t/.local/state/noctalia/settings.toml"
  sed -i '/^\[plugin_settings."pan\/lyrics-on-top"\]/,/^$/s/^screen = .*/screen = "all"/' "$t/.local/state/noctalia/settings.toml"
  sed -i '/^disks_filter/d' "$t/.config/btop/btop.conf"
  sed -i '/enable_ddcutil/s/true.*/false # laptop screens do not need it/' "$t/.config/noctalia/config.toml"
fi
# forcing NVIDIA on a laptop with two graphics chips breaks video and some games
if [ -n "$laptop" ] || [ ! -e /proc/driver/nvidia/version ]; then sed -i '/^LIBVA_DRIVER_NAME/d; /^__GLX_VENDOR_LIBRARY_NAME/d' "$u/config.toml"; fi

# Spotify colours need Spicetify, which is not part of this
if ! command -v spicetify >/dev/null; then sed -i '/community_ids/s/, "spicetify-noctalia"//' "$t/.local/state/noctalia/settings.toml"; fi
if [ -n "$town" ]; then TOWN=$town python3 -I -c 'import json, os; print("\n[location]\naddress = " + json.dumps(os.environ["TOWN"], ensure_ascii=False))' >> "$t/.local/state/noctalia/settings.toml"; fi

# ---- plugins: fetched here in one go, because Noctalia's own download at the first login is slow and can miss one
echo "Downloading plugins"
state=.local/state/noctalia; : > "$t/$state/.setup-complete" # skips Noctalia's first-run window
for source in official community; do
  r="$state/plugins/sources/$source/repo"; [ -e "$HOME/$r" ] && continue
  names=(); while IFS=/ read -r who name; do
    case $who in pan) ;; noctalia) [ $source = official ] && names+=("$name") ;; *) [ $source = community ] && names+=("$name") ;; esac
  done < <(python3 -I -c 'import sys, tomllib; print(*tomllib.load(open(sys.argv[1], "rb"))["plugins"]["enabled"], sep="\n")' "$t/$state/settings.toml")
  g="$t/$r"; mkdir -p "$g"
  # the sparse checkout is only there to fetch these plugins' files at once; afterwards the clone is left as Noctalia makes it
  if git clone -q --origin origin --filter=blob:none --no-checkout "https://github.com/noctalia-dev/$source-plugins" "$g" &&
     git -C "$g" sparse-checkout set "${names[@]}" 2>/dev/null && git -C "$g" checkout -q 2>/dev/null; then
    find "$g" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
    rm -f "$g/.git/index" "$g/.git/info/sparse-checkout" "$g/.git/config.worktree"; git -C "$g" config --unset extensions.worktreeConfig || true
  else echo "  could not get the $source ones; Noctalia will try again at login"; rm -rf "$g"; fi
done

# ---- wallpapers, straight from Wallhaven. One that fails is skipped.
walls="$t/Pictures/Wallpaper"; mkdir -p "$walls"; echo "Downloading wallpapers"
while IFS=$'\t' read -r name url size _; do
  if [ -e "$HOME/Pictures/Wallpaper/$name" ]; then continue; fi
  if ! curl -fsSL --retry 2 -m 120 -o "$walls/$name" "$url" || [ "$(stat -c %s "$walls/$name")" != "$size" ]; then
    echo "  could not get $name"; rm -f "$walls/$name"; continue; fi
  if [[ $name =~ -fit-([0-9]+x[0-9]+)-([0-9]+)-([0-9]+)-([0-9]+x[0-9]+)\. ]]; then # the part of the picture I use
    magick "$walls/$name" -crop "${BASH_REMATCH[1]}+${BASH_REMATCH[2]}+${BASH_REMATCH[3]}" +repage -resize "${BASH_REMATCH[4]}!" -quality 95 "$walls/$name"; fi
done < wallpapers.tsv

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

if [[ $music =~ ^[Yy] ]]; then # its own installer: it asks for the music folder and keeps its own undo
  m="$HOME/rmpc-setup"; [ -d "$m" ] || git clone -q https://github.com/UnderscorePan/rmpc-setup.git "$m" || true
  "$m/install.sh" || echo "The music player is not set up. Try again with: $m/install.sh"
fi

cat <<M

Done${laptop:+, with the laptop changes}. Log out and pick Umbriel on the login screen.
The plugins show up on the bar within a minute of the first login. Stay online for that.
To go back: $repo/install.sh undo
The boot menu, loading screen and login screen are separate, see the README.
M
