# -*- coding: utf-8 -*-
# RC825 original procedural raster icon for #461 Cheat 吹牛牌 (PIL). No third-party imagery or text.
from PIL import Image, ImageDraw, ImageFilter
import random, hashlib
random.seed(825461)
W = 256
img = Image.new('RGBA', (W, W), (0, 0, 0, 0))
px = img.load()
c1 = (186, 84, 110); c2 = (92, 46, 100)
for y in range(W):
    for x in range(W):
        t = (x * 0.35 + y * 0.65) / W
        r = int(c1[0] + (c2[0] - c1[0]) * t); g = int(c1[1] + (c2[1] - c1[1]) * t); b = int(c1[2] + (c2[2] - c1[2]) * t)
        px[x, y] = (r, g, b, 255)
blob = Image.new('RGBA', (W, W), (0, 0, 0, 0))
bd = ImageDraw.Draw(blob)
for _ in range(56):
    x = random.randint(-30, W + 30); y = random.randint(-30, W + 30); rr = random.randint(18, 62)
    col = random.choice([(255, 255, 255, 16), (255, 196, 210, 14), (120, 60, 140, 16), (255, 220, 160, 12)])
    bd.ellipse([x - rr, y - rr, x + rr, y + rr], fill=col)
blob = blob.filter(ImageFilter.GaussianBlur(11))
img = Image.alpha_composite(img, blob)

def rrect(dr, box, rad, fill=None, outline=None, width=1):
    dr.rounded_rectangle(box, radius=rad, fill=fill, outline=outline, width=width)

# shadow layer for the fanned cards
sh = Image.new('RGBA', (W, W), (0, 0, 0, 0))
sd = ImageDraw.Draw(sh)
sd.rounded_rectangle([40, 66, 150, 206], radius=14, fill=(30, 12, 30, 90))
sd.rounded_rectangle([70, 58, 180, 198], radius=14, fill=(30, 12, 30, 90))
sd.rounded_rectangle([100, 50, 210, 190], radius=14, fill=(30, 12, 30, 90))
sh = sh.filter(ImageFilter.GaussianBlur(5))
img = Image.alpha_composite(img, sh)
d = ImageDraw.Draw(img)
# back card (deep violet with lattice)
rrect(d, [40, 62, 150, 202], 14, fill=(58, 44, 114, 255), outline=(228, 214, 255, 255), width=3)
for k in range(3):
    rrect(d, [50 + k * 8, 74 + k * 8, 140 - k * 8, 190 - k * 8], 8, outline=(150, 128, 226, 170), width=2)
# middle card (cream, dark pip)
rrect(d, [74, 54, 184, 194], 14, fill=(250, 244, 232, 255), outline=(176, 150, 132, 255), width=3)
cx, cy = 129, 124
d.ellipse([cx - 15, cy - 15, cx + 15, cy + 15], fill=(46, 52, 78, 255))
d.ellipse([cx - 18, cy - 36, cx - 10, cy - 28], fill=(46, 52, 78, 255))
d.ellipse([cx + 10, cy + 28, cx + 18, cy + 36], fill=(46, 52, 78, 255))
# front card (bright cream, red diamond)
rrect(d, [108, 46, 218, 186], 14, fill=(255, 252, 245, 255), outline=(176, 150, 132, 255), width=3)
cx2, cy2 = 163, 116
d.polygon([(cx2, cy2 - 34), (cx2 + 24, cy2), (cx2, cy2 + 34), (cx2 - 24, cy2)], fill=(214, 62, 74, 255))
d.polygon([(cx2, cy2 - 15), (cx2 + 10, cy2), (cx2, cy2 + 15), (cx2 - 10, cy2)], fill=(255, 236, 236, 230))
d.ellipse([124, 56, 138, 70], fill=(214, 62, 74, 255))
d.ellipse([188, 162, 202, 176], fill=(214, 62, 74, 255))
# accent sparkles + arc
d.arc([18, 20, 78, 80], start=200, end=330, fill=(255, 214, 140, 215), width=5)
d.arc([180, 178, 238, 236], start=20, end=150, fill=(255, 214, 140, 160), width=4)
d.polygon([(62, 40), (66, 50), (76, 54), (66, 58), (62, 68), (58, 58), (48, 54), (58, 50)], fill=(255, 232, 170, 230))
d.polygon([(212, 78), (215, 86), (223, 89), (215, 92), (212, 100), (209, 92), (201, 89), (209, 86)], fill=(255, 232, 170, 200))
mask = Image.new('L', (W, W), 0)
md = ImageDraw.Draw(mask)
md.rounded_rectangle([0, 0, W - 1, W - 1], radius=52, fill=255)
img.putalpha(mask)
out = r'D:\work\one-more\entry\src\main\resources\base\media\gico_cheat.png'
img.save(out, 'PNG')
b = open(out, 'rb').read()
print('icon bytes=%d sha256=%s' % (len(b), hashlib.sha256(b).hexdigest()))