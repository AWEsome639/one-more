# -*- coding: utf-8 -*-
# RC818 original procedural raster icon for #460 Seega (PIL). No third-party imagery or text.
from PIL import Image, ImageDraw, ImageFilter
import random, os, hashlib
random.seed(818460)
W = 256
img = Image.new('RGBA', (W, W), (0, 0, 0, 0))
px = img.load()
c1 = (245, 226, 190); c2 = (226, 206, 160)
for y in range(W):
    for x in range(W):
        t = (x * 0.4 + y * 0.6) / W
        r = int(c1[0] + (c2[0] - c1[0]) * t); g = int(c1[1] + (c2[1] - c1[1]) * t); b = int(c1[2] + (c2[2] - c1[2]) * t)
        px[x, y] = (r, g, b, 255)
blob = Image.new('RGBA', (W, W), (0, 0, 0, 0))
bd = ImageDraw.Draw(blob)
for _ in range(64):
    x = random.randint(-30, W + 30); y = random.randint(-30, W + 30); rr = random.randint(18, 64)
    col = random.choice([(255, 255, 255, 16), (196, 160, 104, 14), (158, 190, 214, 12), (240, 206, 150, 12)])
    bd.ellipse([x - rr, y - rr, x + rr, y + rr], fill=col)
blob = blob.filter(ImageFilter.GaussianBlur(11))
img = Image.alpha_composite(img, blob)
d = ImageDraw.Draw(img)
# 5x5 board grid with a little perspective-free margin
m = 38; step = (W - 2 * m) / 4.0
for k in range(5):
    p = int(round(m + k * step))
    d.line([(m, p), (W - m, p)], fill=(122, 96, 62, 120), width=3)
    d.line([(p, m), (p, W - m)], fill=(122, 96, 62, 120), width=3)
def cc(r, c):
    return (int(round(m + c * step)), int(round(m + r * step)))
# centre square X mark
cx, cy = cc(2, 2); e = 13
d.line([(cx - e, cy - e), (cx + e, cy + e)], fill=(140, 92, 46, 200), width=4)
d.line([(cx - e, cy + e), (cx + e, cy - e)], fill=(140, 92, 46, 200), width=4)
# stones (dark = you, light = computer) in a lively mid-game arrangement
dark_cells = [(0, 0), (1, 1), (2, 1), (3, 3), (4, 2)]
light_cells = [(0, 2), (1, 2), (2, 3), (3, 1), (4, 4)]
def stone(cx, cy, dark):
    global img
    rad = 17
    sh = Image.new('RGBA', (W, W), (0, 0, 0, 0)); sd = ImageDraw.Draw(sh)
    sd.ellipse([cx - rad + 2, cy - rad + 5, cx + rad + 2, cy + rad + 5], fill=(60, 45, 30, 80))
    sh = sh.filter(ImageFilter.GaussianBlur(3))
    img = Image.alpha_composite(img, sh)
    d2 = ImageDraw.Draw(img)
    if dark:
        d2.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=(28, 32, 44, 255), outline=(10, 12, 18, 255), width=2)
        d2.ellipse([cx - rad + 5, cy - rad + 4, cx - rad + 13, cy - rad + 12], fill=(126, 136, 156, 170))
    else:
        d2.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=(250, 246, 236, 255), outline=(148, 130, 100, 255), width=2)
        d2.ellipse([cx - rad + 5, cy - rad + 4, cx - rad + 13, cy - rad + 12], fill=(255, 255, 255, 230))
for (r, c) in dark_cells:
    x, y = cc(r, c); stone(x, y, True)
for (r, c) in light_cells:
    x, y = cc(r, c); stone(x, y, False)
d = ImageDraw.Draw(img)
# amber accent arc near top-left corner and a small sand dune wave at the bottom
d.arc([22, 22, 82, 82], start=200, end=330, fill=(240, 170, 60, 205), width=5)
d.arc([176, 176, 234, 234], start=20, end=150, fill=(240, 170, 60, 160), width=4)
mask = Image.new('L', (W, W), 0)
md = ImageDraw.Draw(mask)
md.rounded_rectangle([0, 0, W - 1, W - 1], radius=52, fill=255)
img.putalpha(mask)
out = r'D:\work\one-more\entry\src\main\resources\base\media\gico_seega.png'
img.save(out, 'PNG')
b = open(out, 'rb').read()
print('saved', len(b), 'sha', hashlib.sha256(b).hexdigest(), 'corner alpha', Image.open(out).convert('RGBA').getpixel((2, 2))[3], 'size', img.size)