#!/usr/bin/env bash
# Builds the boot menu theme from art/ into grub/hoshiyomi/.
set -e; cd "$(dirname "$0")"; G=grub/hoshiyomi; mkdir -p $G
magick art/gb.png -strip -depth 8 -type TrueColor -interlace none PNG24:$G/background.png
# selected line: star on the left, hairline underneath
magick art/bits.png -crop 88x88+656+56 +repage -resize 64x64 -strip PNG32:$G/select_w.png
magick -size 8x64 xc:none -fill '#8fdcffc0' -draw 'rectangle 0,60 7,61' -strip PNG32:$G/select_c.png
magick -size 12x64 xc:none -fill '#8fdcff' -draw 'circle 6,60.5 6,56' -strip PNG32:$G/select_e.png
# thin countdown line
magick -size 4x28 xc:none -fill '#2b4f94' -draw 'rectangle 0,13 3,14' -strip PNG32:$G/bar_c.png
magick -size 4x28 xc:none -fill '#ffffff' -draw 'rectangle 0,12 3,14' -strip PNG32:$G/hl_c.png
F=/usr/share/fonts/inter/Inter.ttc
grub-mkfont -n 'Hoshi' -s 34 -o $G/hoshi-34.pf2 "$F" 2>/dev/null; grub-mkfont -n 'Hoshi' -s 22 -o $G/hoshi-22.pf2 "$F" 2>/dev/null
cat > $G/theme.txt <<'T'
# Hoshiyomi System boot menu. Made for 2560x1440, scales to other sizes.
title-text: ""
desktop-image: "background.png"
desktop-image-scale-method: "crop"
desktop-image-h-align: "left"
desktop-color: "#050a1a"
terminal-font: "Unifont Regular 16"
terminal-left: "10%"
terminal-top: "10%"
terminal-width: "80%"
terminal-height: "80%"
terminal-border: "0"

+ boot_menu {
  left = 5%
  top = 50%
  width = 44%
  height = 32%
  item_font = "Hoshi Regular 34"
  item_color = "#a9c6ee"
  selected_item_font = "Hoshi Regular 34"
  selected_item_color = "#ffffff"
  item_height = 64
  item_padding = 12
  item_spacing = 10
  icon_width = 0
  icon_height = 0
  item_icon_space = 0
  selected_item_pixmap_style = "select_*.png"
  scrollbar = false
}

+ label {
  left = 8%
  top = 85%
  id = "__timeout__"
  text = "Starting in %d"
  font = "Hoshi Regular 22"
  color = "#8fdcff"
}

+ progress_bar {
  left = 8%
  top = 87%
  width = 24%
  height = 28
  id = "__timeout__"
  text = ""
  font = "Hoshi Regular 22"
  text_color = "#0a1738"
  bar_style = "bar_*.png"
  highlight_style = "hl_*.png"
}

+ label {
  left = 8%
  top = 91%
  text = "up / down  select       enter  start       e  edit"
  font = "Hoshi Regular 22"
  color = "#7fa3da"
}
T
