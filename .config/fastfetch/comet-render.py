#!/usr/bin/env python3
"""Draw comet-frames.txt as a moving picture in the terminal theme's colours.

comet.kitty      the picture, as kitty graphics codes; sending it again swaps it in place
comet-cells.txt  the spot it shows in, as text, used as fastfetch's logo
"""
import base64, io, os, re, subprocess
from PIL import Image, ImageDraw, ImageFont

here = os.path.dirname(os.path.realpath(__file__))
theme = os.path.expanduser("~/.config/kitty/themes/noctalia.conf")
CW, CH, COLS, ROWS = 20, 50, 30, 13  # twice the size of a terminal cell, so it stays sharp

colours = dict(re.findall(r"^color(\d+)\s+(#\w{6})", open(theme).read(), re.M))
path = subprocess.run(["fc-match", "-f", "%{file}", "JetBrains Mono:bold"], capture_output=True, text=True).stdout
font = ImageFont.truetype(path, 33)

def draw(text):
    img = Image.new("RGBA", (CW * COLS, CH * ROWS))
    pen, colour = ImageDraw.Draw(img), "#ffffff"
    for row, line in enumerate(text.strip("\n").split("\n")):
        col = 0
        for code, char in re.findall(r"\x1b\[([\d;]*)m|(.)", line):
            if char:
                if char != " ":
                    pen.text((col * CW + CW / 2, row * CH + CH * 0.74), char, colour, font, anchor="ms")
                col += 1
            else:
                for n in map(int, filter(None, code.split(";"))):
                    n = n - 30 if 30 <= n <= 37 else n - 82 if 90 <= n <= 97 else None
                    colour = colours.get(str(n), colour)
    return img

frames = [draw(f) for f in open(f"{here}/comet-frames.txt").read().split("\f") if f.strip()]
ID = 0xC03E7  # any fixed number; the cells' text colour carries it

def code(keys, data=b""):
    data = base64.b64encode(data).decode()
    parts = [data[i:i + 4096] for i in range(0, len(data), 4096)] or [""]
    out = ""
    for n, part in enumerate(parts):
        head = f"{keys},q=2" if n == 0 else ("a=f,q=2" if keys.startswith("a=f") else "q=2")
        out += f"\x1b_G{head},m={int(n < len(parts) - 1)};{part}\x1b\\"
    return out

def png(img):
    buf = io.BytesIO()
    img.save(buf, "PNG")
    return buf.getvalue()

out = code(f"a=T,U=1,i={ID},f=100,c={COLS},r={ROWS}", png(frames[0]))
for f in frames[1:]:
    out += code(f"a=f,i={ID},f=100,X=1,z=80", png(f))
out += code(f"a=a,i={ID},r=1,z=80") + code(f"a=a,i={ID},s=3,v=1")

marks = [chr(int(c, 16)) for c in (
    "305 30D 30E 310 312 33D 33E 33F 346 34A 34B 34C 350 351 352 "
    "357 35B 363 364 365 366 367 368 369 36A 36B 36C 36D 36E 36F").split()]
colour = f"\x1b[38;2;{ID >> 16};{ID >> 8 & 255};{ID & 255}m"
cells = "".join(colour + "".join("\U0010EEEE" + marks[r] + marks[c] for c in range(COLS)) + "\x1b[0m\n" for r in range(ROWS))

for name, text in ("comet-cells.txt", cells), ("comet.kitty", out):
    with open(f"{here}/{name}.tmp", "w") as f:
        f.write(text)
    os.replace(f"{here}/{name}.tmp", f"{here}/{name}")
