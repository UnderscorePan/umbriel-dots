# umbriel-dots

My desktop on CachyOS: [Umbriel](https://github.com/noctalia-dev/umbriel) for windows and [Noctalia](https://github.com/noctalia-dev/noctalia) for the bar and menus. Colours follow the wallpaper.

It also has a matching boot, the Hoshiyomi System: boot menu, loading screen, login and a short welcome.

| | |
| --- | --- |
| ![Boot menu](pictures/boot-menu.jpg) | ![Loading screen](pictures/loading.jpg) |
| ![Login screen](pictures/login.jpg) | ![Welcome](pictures/welcome.jpg) |

## Set it up on another PC

This is for CachyOS or Arch.

```bash
git clone https://github.com/UnderscorePan/umbriel-dots.git
cd umbriel-dots
./install.sh
```

- It lists missing packages and stops. It does not install any.
- It saves every file it replaces. `./install.sh undo` puts them back.
- Run it while Noctalia is closed, for example from Plasma. A running Noctalia would write over the new settings.
- Keep the cloned folder, because the undo command is in it.

On a laptop it puts all five desktops on the built-in screen, adds the battery to the bar, and leaves out my monitors, drawing tablet, `Xft.dpi` and NVIDIA lines. Use `./install.sh --laptop` if it does not notice the battery.

Then open Noctalia's Settings, install the plugins listed below, pick a wallpaper, and set your town for the weather.

`./update.sh` copies my live settings back into this repo, without my location, wallpapers and monitor serial numbers.

## The boot

`install.sh` turns on the welcome. The other parts change system files, so each one is its own command. Run them from `~/.local/share/observatory/suisei-boot`:

| Command | What it does | To undo |
| --- | --- | --- |
| `sudo ./hoshiyomi-boot login` | Look of the Noctalia login screen | `sudo ./hoshiyomi-boot undo-login` |
| `sudo ./hoshiyomi-boot try-loading` | Loading screen on the LTS kernel only, to try it | `sudo ./hoshiyomi-boot undo-loading` |
| `sudo ./hoshiyomi-boot loading` | Loading screen on every kernel | `sudo ./hoshiyomi-boot undo-loading` |
| `sudo ./hoshiyomi-boot menu` | Boot menu | `sudo ./hoshiyomi-boot undo-menu` |

- **Login:** needs [noctalia-greeter](https://github.com/noctalia-dev/noctalia-greeter) already set up with greetd.
- **Loading screen:** needs Plymouth, mkinitcpio, and `splash` in the kernel options.
- **Boot menu:** needs GRUB. It does not work with systemd-boot or Limine.
- The first loading screen command and the boot menu command take a Snapper snapshot, and stop if they cannot. They also stop if the PC boots in another way.
- If the loading screen ever freezes, press `e` in the boot menu, delete `splash`, then press Ctrl + X.
- To turn the welcome off: `systemctl --user disable hoshiyomi-welcome.service`

The art is drawn by code in `boot-art.html`. `draw.sh` and the `build-*.sh` scripts rebuild it, and need Chromium, ImageMagick, FFmpeg and `grub-mkfont`.

## What is here

| File | What it does |
| --- | --- |
| `.config/umbriel/config.toml` | Shortcuts, tiling, window rules, startup apps |
| `.config/umbriel/outputs.toml` | Two 1440p monitors at different scales |
| `.config/noctalia/config.toml` | Password prompts and monitor brightness |
| `.local/state/noctalia/settings.toml` | The floating bar, its grouped pills, plugins and theme |
| `.config/kitty/kitty.conf` | Terminal |
| `.config/umbriel/ease-out.toml` | Window animations. Delete it for Umbriel's defaults |
| `.config/fastfetch/` | System info in the terminal, with an animated comet in the theme's colours |
| `.config/fish/comet-greeting.fish` | Shows that comet when a terminal opens |
| `.local/bin/umbriel-bar-slide` | Slides the bar away when a window goes fullscreen |
| `.config/luciole/settings.toml` | File manager |
| `.config/umbriel-mimeapps.list` | Opens folders in Luciole, only in Umbriel |
| `.config/systemd/user/observatory-umbriel-env.service` | Clears Umbriel's settings at logout so Plasma starts clean |
| `.config/systemd/user/hoshiyomi-welcome.service` | Plays the welcome at login |
| `.local/share/observatory/suisei-boot/` | The boot menu, loading screen, login look and welcome |

`install.sh` fills in `$HOME` in these files. If you copy one by hand, put your own home folder there.

## Packages

From the Arch and CachyOS repos:

`umbriel` `xdg-desktop-portal-umbriel` `noctalia` `noctalia-greeter` `luciole` `kitty` `fish` `fastfetch` `mpv` `jq` `python-pillow` `capitaine-cursors` `inter-font` `ttf-jetbrains-mono` `noto-fonts` `noto-fonts-cjk` `wl-clipboard` `grim` `slurp` `wf-recorder` `ddcutil` `xorg-xrdb`

Super + B opens Zen Browser, which is `zen-browser-bin` in the AUR. Qt apps use Plasma's theme, so without Plasma they also need `plasma-integration`.

Noctalia plugins, turned on in its Settings: Umbriel Displays, Umbriel Keybinds, Umbriel Settings, Media Lyrics, Wallhaven, Screen Toolkit, Discord Voice Controls, Translator.

## Change these for your PC

`install.sh` does the first four on a laptop.

- **Monitors:** names, resolution and scale in `outputs.toml`. The desktop numbers are set there too.
- **Drawing tablet:** `map_to_output` under `[input.tablet]`. Remove it if you have no tablet.
- **NVIDIA:** remove `LIBVA_DRIVER_NAME` and `__GLX_VENDOR_LIBRARY_NAME` if you use another graphics card.
- **`Xft.dpi: 128`:** this is 96 times my 1.333 scale. It is meant to stop Steam cutting off its pop-ups.
- **Mouse speed:** `sensitivity` is -0.9, which is slow.
- **Terminal colours:** `kitty.conf` includes `themes/noctalia.conf`, which Noctalia writes.
- **Wallpapers:** mine are not included, because I did not make them.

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
| Super + Shift + R | Screen tools: record, GIF and more |
| Super + Alt + R | Stop recording |
