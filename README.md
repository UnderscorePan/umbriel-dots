# umbriel-dots

My desktop on CachyOS: [Umbriel](https://github.com/noctalia-dev/umbriel) for windows and [Noctalia](https://github.com/noctalia-dev/noctalia) for the bar and menus. Colours follow the wallpaper.

These files are for reading and borrowing from. There is no installer, so back up your own configs before you copy anything.

## What is here

| File | What it does |
| --- | --- |
| `.config/umbriel/config.toml` | Shortcuts, tiling, window rules, startup apps |
| `.config/umbriel/outputs.toml` | Two 1440p monitors at different scales |
| `.config/noctalia/config.toml` | Password prompts and monitor brightness |
| `.local/state/noctalia/settings.toml` | The floating bar, its grouped pills, plugins and theme |
| `.config/kitty/kitty.conf` | Terminal |
| `.config/fastfetch/config.jsonc` | System info in the terminal |
| `.config/luciole/settings.toml` | File manager |
| `.config/umbriel-mimeapps.list` | Opens folders in Luciole, only in Umbriel |
| `.config/hypr/scripts/record.sh` | Records part of the screen |
| `.config/systemd/user/observatory-umbriel-env.service` | Clears Umbriel's settings at logout so Plasma starts clean |

## Packages

From the Arch and CachyOS repos:

`umbriel` `xdg-desktop-portal-umbriel` `noctalia` `luciole` `kitty` `fastfetch` `ddcutil` `xorg-xrdb` `gpu-screen-recorder` `slurp`

Noctalia plugins, turned on in its Settings: Umbriel Displays, Media Lyrics, Umbriel Keybinds, Wallhaven.

## Change these for your PC

- **Monitors:** names, resolution and scale in `outputs.toml`. The desktop numbers are set there too.
- **Drawing tablet:** `map_to_output` under `[input.tablet]`. Remove it if you have no tablet.
- **NVIDIA:** remove `LIBVA_DRIVER_NAME` and `__GLX_VENDOR_LIBRARY_NAME` if you use another graphics card.
- **`Xft.dpi: 128`:** this is 96 times my 1.333 scale. It is meant to stop Steam cutting off its pop-ups.
- **Mouse speed:** `sensitivity` is -0.8, which is slow.
- **Clearing settings at logout:** run `systemctl --user enable observatory-umbriel-env.service` if you also use Plasma.
- **Terminal colours:** `kitty.conf` includes `themes/noctalia.conf`, which Noctalia writes.
- **Terminal picture:** `suisei.gif` and my wallpapers are not included, because I did not make them.

## Main shortcuts

| Keys | Action |
| --- | --- |
| Super | Home panel |
| Super + / | Every shortcut |
| Super + Space | App launcher |
| Alt + Enter | Terminal |
| Super + E | Files |
| Alt + Q | Close window |
| Alt + 1 to 5 | Switch desktop |
| Alt + H J K L | Move between windows |
| Super + Shift + S | Screenshot |
| Super + Shift + R | Record the screen |
