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
  .config/btop/btop.conf .config/zathura/zathurarc
  $S/{hoshiyomi-boot,boot-art.html,draw.sh,build-grub.sh,build-plymouth.sh,build-welcome.sh}
  $S/login/greeter.toml $S/art/login.png $S/welcome/{hoshiyomi-welcome,keys.conf,welcome.mkv}
)
for f in "${files[@]}"; do install -D -m"$(stat -c %a "$HOME/$f")" "$HOME/$f" "$f"; done
for d in grub plymouth; do rm -rf "$S/$d"; cp -r "$HOME/$S/$d" "$S/"; done
# my own Noctalia plugins; Noctalia downloads the others itself
P=.local/share/observatory/noctalia-plugins; rm -rf "$P"; mkdir -p "$P"; cp -r "$HOME/$P/." "$P/"
# monitors by port, not by serial number
python3 -I - "$HOME" <<'P'
import json, re, subprocess, sys, pathlib, tomllib, urllib.request
home = sys.argv[1]
out = pathlib.Path(home, ".config/umbriel/outputs.toml").read_text()
names = re.findall(r'^(\S+) "(.*) \(\S+\)"$', subprocess.run(["umbriel", "outputs"], capture_output=True, text=True).stdout, re.M)
for port, model in names: out = out.replace(f'[output."{model}"]', f'[output."{port}"]')
left = [n for n in re.findall(r'^\[output\."(.*)"\]', out, re.M) if " " in n]
if left: sys.exit("A monitor is not connected, so its serial number would end up in the repo. Connect it and run this again.")
pathlib.Path(".config/umbriel/outputs.toml").write_text(out)
# settings.toml: leave out where I live, per-monitor boxes, and settings of plugins that are not used
p = pathlib.Path(".local/state/noctalia/settings.toml"); keep = []; skip = False; text = p.read_text(); live = tomllib.loads(text)
used = set(live["plugins"]["enabled"]) | {"pan/" + d.name for d in pathlib.Path(".local/share/observatory/noctalia-plugins").iterdir()}
for line in text.splitlines():
    if m := re.match(r'\s*\[+(.+?)\]+\s*$', line):
        plugin = re.match(r'plugin_settings\."(.+?)"', m[1])
        skip = bool(re.match(r'(location|wallpaper|lockscreen_widgets|desktop_widgets)\b', m[1]) or plugin and plugin[1] not in used)
    if not skip: keep.append(line)
out = "\n".join(keep).rstrip() + "\n"
# favourite wallpapers: only links, which install.sh downloads. Ones not on Wallhaven, or not safe for work, stay out.
rows = []; favs = ""; current = live["wallpaper"]["default"]["path"].rsplit("/", 1)[-1]; default = None
for fav in live["wallpaper"].get("favorite", []):
    name = fav["path"].rsplit("/", 1)[-1]; m = re.match(r'wallhaven-([a-z0-9]{6})(-fit-\d+x\d+-\d+-\d+-\d+x\d+)?\.(jpg|png)$', name)
    if not m: print("Left out, not from Wallhaven:", name); continue
    req = urllib.request.Request(f"https://wallhaven.cc/api/v1/w/{m[1]}", headers={"User-Agent": "curl/8"})
    info = json.load(urllib.request.urlopen(req, timeout=20))["data"]
    if info["purity"] != "sfw": print("Left out, not safe for work:", name); continue
    rows.append("\t".join([name, info["path"], str(info["file_size"]), info["source"] or info["url"]]))
    fav = {**fav, "path": f"{home}/Pictures/Wallpaper/{name}"}
    favs += "\n[[wallpaper.favorite]]\n" + "".join(f"{k} = {json.dumps(v)}\n" for k, v in fav.items())
    if name == current or default is None: default = name
if rows:
    pathlib.Path("wallpapers.tsv").write_text("\n".join(rows) + "\n")
    out += f'\n[wallpaper.default]\npath = "{home}/Pictures/Wallpaper/{default}"\n' + favs
tomllib.loads(out); p.write_text(out)
c = pathlib.Path(".config/umbriel/config.toml"); c.write_text(re.sub(r'^DCONF_PROFILE.*\n', '', c.read_text(), flags=re.M))
P
# no home folder name: install.sh puts the right one in
grep -rlI --exclude-dir=.git --exclude='*.sh' "$HOME" . | while read -r f; do sed -i "s#$HOME#\$HOME#g" "$f"; done || true
bad='address *=|[Tt]oken *=|password *=|"[^"]*[0-9]{10,}[^"]*"|^\[output\."[^"]* [^"]*"'
if grep -rnIF --exclude-dir=.git --exclude='*.sh' -e "$HOME" . || grep -rnIE --exclude-dir=.git --exclude='*.sh' --exclude='*.luau' -e "$bad" .; then echo "^ These lines may be private. Check them before committing."; exit 1; fi
echo "Copied. Look at it with: git diff"
