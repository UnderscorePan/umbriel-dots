#!/usr/bin/env bash
# Copies the live settings into this repo, without private or PC-only parts. Look at `git diff` before committing.
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
S=.local/share/observatory/suisei-boot
files=(
  .config/umbriel/{config,ease-out}.toml
  .config/noctalia/config.toml .local/state/noctalia/settings.toml
  .config/kitty/kitty.conf .config/luciole/settings.toml .config/umbriel-mimeapps.list
  .config/fastfetch/{config.jsonc,comet-ascii.txt,comet-frames.txt,comet-render.py,comet-theme-changed.fish}
  .config/systemd/user/{observatory-umbriel-env,hoshiyomi-welcome}.service
  .local/bin/umbriel-bar-slide
  $S/{hoshiyomi-boot,boot-art.html,draw.sh,build-grub.sh,build-plymouth.sh,build-welcome.sh}
  $S/login/greeter.toml $S/art/login.png $S/welcome/{hoshiyomi-welcome,keys.conf,welcome.mkv}
)
for f in "${files[@]}"; do install -D -m"$(stat -c %a "$HOME/$f")" "$HOME/$f" "$f"; done
for d in grub plymouth; do rm -rf "$S/$d"; cp -r "$HOME/$S/$d" "$S/"; done
# monitors by port, not by serial number
python3 -I - "$HOME" <<'P'
import re, subprocess, sys, pathlib
home = sys.argv[1]
out = pathlib.Path(home, ".config/umbriel/outputs.toml").read_text()
names = re.findall(r'^(\S+) "(.*) \(\S+\)"$', subprocess.run(["umbriel", "outputs"], capture_output=True, text=True).stdout, re.M)
for port, model in names: out = out.replace(f'[output."{model}"]', f'[output."{port}"]')
left = [n for n in re.findall(r'^\[output\."(.*)"\]', out, re.M) if " " in n]
if left: sys.exit("A monitor is not connected, so its serial number would end up in the repo. Connect it and run this again.")
pathlib.Path(".config/umbriel/outputs.toml").write_text(out)
# settings.toml: leave out where I live, my wallpaper files and per-monitor boxes
p = pathlib.Path(".local/state/noctalia/settings.toml"); keep = []; skip = False
for line in p.read_text().splitlines():
    if m := re.match(r'\s*\[+(.+?)\]+\s*$', line): skip = re.match(r'(location|wallpaper|lockscreen_widgets)\b', m[1]) is not None
    if not skip: keep.append(line)
p.write_text("\n".join(keep).rstrip() + "\n")
c = pathlib.Path(".config/umbriel/config.toml"); c.write_text(re.sub(r'^DCONF_PROFILE.*\n', '', c.read_text(), flags=re.M))
P
# no home folder name: install.sh puts the right one in
grep -rlI --exclude-dir=.git --exclude='*.sh' "$HOME" . | while read -r f; do sed -i "s#$HOME#\$HOME#g" "$f"; done || true
bad='address *=|[Tt]oken *=|password *=|"[^"]*[0-9]{10,}[^"]*"|^\[output\."[^"]* [^"]*"'
if grep -rnIE --exclude-dir=.git --exclude='*.sh' -e "$HOME" -e "$bad" .; then echo "^ These lines may be private. Check them before committing."; exit 1; fi
echo "Copied. Look at it with: git diff"
