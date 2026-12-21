"""Generates the Google Play feature graphic (1024x500) from
assets/icon/handpan.png.

Usage (needs Pillow and Flutter on the PATH):
python3 tool/generate_feature_graphic.py
"""
import os
import shutil
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageFilter
os.chdir(Path(__file__).resolve().parent.parent)
W, H = 1024, 500
# Roboto ships with the Flutter SDK.
FONTS = Path(shutil.which('flutter')).resolve().parent / 'cache/artifacts/material_fonts'
img = Image.new('RGB', (W, H))
# Calm vertical gradient, deep sea to night, with a soft teal glow.
top, bottom = (0x1C, 0x30, 0x38), (0x13, 0x20, 0x2A)
px = img.load()
for y in range(H):
    t = y / (H - 1)
    for x in range(W):
        c = [round(top[i] + (bottom[i] - top[i]) * t) for i in range(3)]
        px[x, y] = tuple(c)
glow = Image.new('L', (W, H), 0)
ImageDraw.Draw(glow).ellipse([20, -40, 500, 540], fill=110)
glow = glow.filter(ImageFilter.GaussianBlur(90))
teal = Image.new('RGB', (W, H), (0x3E, 0x7C, 0x7A))
img = Image.composite(teal, img, glow)

pan = Image.open('assets/icon/handpan.png').convert('RGBA')
size = 380
pan = pan.resize((size, size), Image.LANCZOS)
# Soft shadow under the handpan.
shadow = Image.new('L', (W, H), 0)
cx, cy = 255, H // 2
ImageDraw.Draw(shadow).ellipse([cx - size//2 + 10, cy - size//2 + 22, cx + size//2 + 10, cy + size//2 + 22], fill=150)
shadow = shadow.filter(ImageFilter.GaussianBlur(18))
img = Image.composite(Image.new('RGB', (W, H), (8, 14, 18)), img, shadow)
img = img.convert('RGBA')
img.alpha_composite(pan, (cx - size // 2, cy - size // 2))

d = ImageDraw.Draw(img)
x = 500
size_pt = 76
while True:
    title = ImageFont.truetype(f'{FONTS}/Roboto-Light.ttf', size_pt)
    if d.textlength('Open Handpan', font=title) <= W - x - 56:
        break
    size_pt -= 1
sub = ImageFont.truetype(f'{FONTS}/Roboto-Regular.ttf', 30)
d.text((x, 168), 'Open Handpan', font=title, fill=(0xF3, 0xEE, 0xE4))
d.line([(x + 4, 268), (x + 110, 268)], fill=(0xD9, 0xA4, 0x41), width=3)
d.text((x, 292), 'Learn the handpan.', font=sub, fill=(0xC9, 0xDB, 0xD4))
d.text((x, 334), 'The app listens as you play.', font=sub, fill=(0xC9, 0xDB, 0xD4))
img.convert('RGB').save('assets/icon/feature_graphic.png', optimize=True)
