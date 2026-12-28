#!/usr/bin/env bash
# Builds the loading screen theme from art/ into plymouth/hoshiyomi/.
set -e; cd "$(dirname "$0")"; T=plymouth/hoshiyomi; mkdir -p $T
magick art/pb.png -strip -depth 8 PNG24:$T/background.png
magick art/comet.png -channel A -evaluate subtract 5% -evaluate multiply 1.0526 +channel PNG32:art/comet-tight.png
place=""; for n in comet up down; do
  a=$n; [ $n = comet ] && a=comet-tight
  g=$(magick art/$a.png -format '%@' info:); magick art/$a.png -crop $g +repage -strip PNG32:$T/$n.png
  o=${g#*+}; place+="$n.x = ${o%+*}; $n.y = ${o#*+};"$'\n'; done
magick art/bits.png -crop 160x120+20+40 +repage -strip PNG32:$T/star.png
magick art/bits.png -crop 90x40+296+72 +repage -strip PNG32:$T/ready.png
magick art/bits.png -crop 8x132+274+149 +repage -strip PNG32:$T/tick.png
magick -size 8x3 xc:white PNG24:$T/line.png
cat > $T/hoshiyomi.plymouth <<'P'
[Plymouth Theme]
Name=Hoshiyomi System
Description=A comet crossing a dark blue sky
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/hoshiyomi
ScriptFile=/usr/share/plymouth/themes/hoshiyomi/hoshiyomi.script
P
{ echo "# Hoshiyomi System loading screen. Drawn for 2560x1440, scaled to fit other sizes."; echo "$place"; cat <<'P'
W = Window.GetWidth(); H = Window.GetHeight();
s = Math.Min(W / 2560, H / 1440); ox = (W - 2560 * s) / 2; oy = (H - 1440 * s) / 2;
Window.SetBackgroundTopColor(0.004, 0.012, 0.04); Window.SetBackgroundBottomColor(0.012, 0.031, 0.086);
booting = !(Plymouth.GetMode() == "shutdown" || Plymouth.GetMode() == "reboot");

fun load(name) {
  local.i = Image(name);
  if (s != 1) i = i.Scale(i.GetWidth() * s, i.GetHeight() * s);
  return i;
}
fun put(image, x, y, z) {
  local.p = Sprite(image);
  p.SetPosition(ox + x * s, oy + y * s, z);
  return p;
}

sky.sprite = put(load("background.png"), 0, 0, -100); # sprites vanish unless something holds them
if (booting) words.sprite = put(load("up.png"), up.x, up.y, 10); else words.sprite = put(load("down.png"), down.x, down.y, 10);
comet.sprite = put(load("comet.png"), -9999, comet.y, 1);
star.sprite = put(load("star.png"), 70, 1216, 21);
line.image = Image("line.png"); line.sprite = Sprite();
if (booting) {
  ready.image = load("ready.png"); tick.image = load("tick.png");
  for (i = 0; i < 4; i++) {
    item[i].word = put(ready.image, 1426 + i * 235, 936, 11); item[i].tick = put(tick.image, 1404 + i * 235, 849, 11);
    item[i].at = 0.18 + i * 0.21; item[i].word.SetOpacity(0); item[i].tick.SetOpacity(0);
  }
}

shown = 0; real = 0; clock = 0; drawn = -1;
fun refresh() {
  # Follow the real progress, but keep gliding on fast boots where it jumps.
  target = Math.Max(real, 1 - 1 / (1 + clock / 1.6));
  shown += (target - shown) * 0.1;
  comet.sprite.SetX(ox + (comet.x + (shown - 1) * 2250) * s);
  star.sprite.SetX(ox + (70 + shown * 1810) * s);
  local.w = Math.Int(shown * 1810 * s);
  if (w > 0 && w != drawn) {
    line.sprite.SetImage(line.image.Scale(w, 3)); line.sprite.SetPosition(ox + 150 * s, oy + 1274 * s, 20); drawn = w;
  }
  if (booting) for (i = 0; i < 4; i++) {
    local.o = Math.Clamp((shown - item[i].at) * 12, 0, 1);
    item[i].word.SetOpacity(o); item[i].tick.SetOpacity(o);
  }
}
Plymouth.SetRefreshFunction(refresh);
Plymouth.SetBootProgressFunction(fun (time, progress) { clock = time; if (progress > real) real = progress; });

# Messages from the system, such as a disk check or a password question.
note = Sprite(); note.SetPosition(ox + 1430 * s, oy + 1160 * s, 30);
fun say(text) { note.SetImage(Image.Text(text, 0.56, 0.86, 1)); }
Plymouth.SetMessageFunction(say);
Plymouth.SetHideMessageFunction(fun (text) { note.SetImage(Image.Text("", 1, 1, 1)); });
Plymouth.SetDisplayPasswordFunction(fun (prompt, bullets) {
  dots = ""; for (i = 0; i < bullets; i++) dots += "* ";
  say(prompt + "  " + dots);
});
Plymouth.SetDisplayQuestionFunction(fun (prompt, entry) { say(prompt + "  " + entry); });
Plymouth.SetDisplayNormalFunction(fun () { note.SetImage(Image.Text("", 1, 1, 1)); });
P
} > $T/hoshiyomi.script
