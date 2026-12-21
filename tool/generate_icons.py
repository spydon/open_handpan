"""Generates the Android and web app icons from assets/icon/handpan.png.

Usage (needs Pillow): python3 tool/generate_icons.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
HANDPAN = Image.open(ROOT / 'assets/icon/handpan.png').convert('RGBA')
BACKGROUND = (0x1C, 0x30, 0x38, 255)  # AppColors.deepSea
BACKGROUND_HEX = '#1C3038'


def handpan(size: int) -> Image.Image:
    return HANDPAN.resize((size, size), Image.LANCZOS)


def compose(size: int, scale: float, background=BACKGROUND, radius=0.0):
    """The handpan at [scale] of [size], centred on a (rounded) square."""
    out = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    if background:
        ss = 4
        bg = Image.new('L', (size * ss, size * ss), 0)
        ImageDraw.Draw(bg).rounded_rectangle(
            [0, 0, size * ss - 1, size * ss - 1], radius * size * ss, fill=255
        )
        mask = bg.resize((size, size), Image.LANCZOS)
        out.paste(Image.new('RGBA', (size, size), background), (0, 0), mask)
    pan = handpan(round(size * scale))
    offset = (size - pan.width) // 2
    out.alpha_composite(pan, (offset, offset))
    return out


def save(image: Image.Image, path: str):
    target = ROOT / path
    target.parent.mkdir(parents=True, exist_ok=True)
    image.save(target, optimize=True)


DENSITIES = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
res = 'android/app/src/main/res'
for name, factor in DENSITIES.items():
    # Legacy icon (48dp), rounded square.
    save(compose(round(48 * factor), 0.84, radius=0.22),
         f'{res}/mipmap-{name}/ic_launcher.png')
    # Adaptive foreground (108dp canvas, 66dp safe zone).
    save(compose(round(108 * factor), 66 / 108, background=None),
         f'{res}/mipmap-{name}/ic_launcher_foreground.png')

save_xml = [
    (f'{res}/mipmap-anydpi-v26/ic_launcher.xml',
     '<?xml version="1.0" encoding="utf-8"?>\n'
     '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
     '    <background android:drawable="@color/ic_launcher_background" />\n'
     '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
     '</adaptive-icon>\n'),
    (f'{res}/values/ic_launcher_background.xml',
     '<?xml version="1.0" encoding="utf-8"?>\n'
     '<resources>\n'
     f'    <color name="ic_launcher_background">{BACKGROUND_HEX}</color>\n'
     '</resources>\n'),
]
for path, text in save_xml:
    target = ROOT / path
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(text)

# Web: regular icons, maskable icons (80% safe circle) and the favicon.
for size in (192, 512):
    save(compose(size, 0.86, radius=0.22), f'web/icons/Icon-{size}.png')
    save(compose(size, 0.72), f'web/icons/Icon-maskable-{size}.png')
save(compose(64, 0.96, background=None), 'web/favicon.png')

# Google Play listing icon: 512x512, full-bleed square (Play rounds the
# corners itself).
save(compose(512, 0.84).convert('RGB'), 'assets/icon/play_store_icon.png')

# Small logo shown in the app itself (top bar of the home screen).
save(compose(192, 1, background=None), 'assets/icon/logo.png')
