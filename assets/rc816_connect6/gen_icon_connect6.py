# -*- coding: utf-8 -*-
from PIL import Image, ImageDraw, ImageFilter
import random
# inspect existing icon corners
im0 = Image.open(r'D:\work\one-more\entry\src\main\resources\base\media\gico_lunar_lander.png').convert('RGBA')
print('lunar corner alpha', im0.getpixel((2,2))[3], 'center', im0.getpixel((128,128))[3], 'size', im0.size)
random.seed(816459)
W = 256
img = Image.new('RGBA', (W, W), (0,0,0,0))
px = img.load()
# watercolor-ish background: diagonal gradient + low-alpha blobs
c1 = (244, 225, 188); c2 = (214, 230, 240)
for y in range(W):
    for x in range(W):
        t = (x * 0.55 + y * 0.45) / W
        r = int(c1[0] + (c2[0]-c1[0]) * t); g = int(c1[1] + (c2[1]-c1[1]) * t); b = int(c1[2] + (c2[2]-c1[2]) * t)
        px[x, y] = (r, g, b, 255)
blob = Image.new('RGBA', (W, W), (0,0,0,0))
bd = ImageDraw.Draw(blob)
for _ in range(70):
    x = random.randint(-30, W+30); y = random.randint(-30, W+30); rr = random.randint(18, 70)
    col = random.choice([(255,255,255,14), (190,170,130,12), (160,190,215,12), (235,200,150,10)])
    bd.ellipse([x-rr, y-rr, x+rr, y+rr], fill=col)
blob = blob.filter(ImageFilter.GaussianBlur(11))
img = Image.alpha_composite(img, blob)
d = ImageDraw.Draw(img)
# faint board grid (5 lines each way) rotated feel: straight inside margin
m = 34
for k in range(5):
    p = m + k * (W - 2*m) // 4
    d.line([(m, p), (W-m, p)], fill=(122, 96, 62, 70), width=2)
    d.line([(p, m), (p, W-m)], fill=(122, 96, 62, 70), width=2)
# six stones along diagonal from bottom-left to top-right
pts = [(64, 192), (90, 167), (116, 142), (142, 118), (168, 94), (194, 69)]
for i, (cx, cy) in enumerate(pts):
    rad = 18
    # soft shadow
    sh = Image.new('RGBA', (W, W), (0,0,0,0)); sd = ImageDraw.Draw(sh)
    sd.ellipse([cx-rad+2, cy-rad+4, cx+rad+2, cy+rad+4], fill=(60, 45, 30, 70))
    sh = sh.filter(ImageFilter.GaussianBlur(3))
    img = Image.alpha_composite(img, sh)
    d = ImageDraw.Draw(img)
    if i % 2 == 0:
        d.ellipse([cx-rad, cy-rad, cx+rad, cy+rad], fill=(30, 34, 46, 255), outline=(12, 14, 20, 255), width=2)
        d.ellipse([cx-rad+6, cy-rad+5, cx-rad+13, cy-rad+12], fill=(120, 130, 150, 150))
    else:
        d.ellipse([cx-rad, cy-rad, cx+rad, cy+rad], fill=(250, 246, 236, 255), outline=(150, 132, 104, 255), width=2)
        d.ellipse([cx-rad+6, cy-rad+5, cx-rad+13, cy-rad+12], fill=(255, 255, 255, 220))
# amber accent arc near top-left
d.arc([22, 22, 82, 82], start=200, end=330, fill=(240, 170, 60, 200), width=5)
# rounded-corner mask
mask = Image.new('L', (W, W), 0)
md = ImageDraw.Draw(mask)
md.rounded_rectangle([0, 0, W-1, W-1], radius=52, fill=255)
img.putalpha(mask)
out = r'D:\work\one-more\entry\src\main\resources\base\media\gico_connect6.png'
img.save(out, 'PNG')
import os, hashlib
b = open(out, 'rb').read()
print('saved', len(b), 'sha', hashlib.sha256(b).hexdigest()[:16], 'corner alpha', Image.open(out).convert('RGBA').getpixel((2,2))[3], 'ct', b[25])