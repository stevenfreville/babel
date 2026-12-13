# Silhouettes de la tour vue de côté, à 8, 15 et 30 étages : aujourd'hui (sommet 2,9 m) et trois façons
# d'avoir un sommet beaucoup plus fin (B et C : la rampe s'affine aussi) en gardant la grosse base (9,6 m). Rendu : silhouettes.png.
import math
from PIL import Image, ImageDraw, ImageFont

H = 1.7
R0 = 4.8
SPAN_MIN = 6

def shape(r_end, k):
    def fn(y, nf):
        u = max(0.0, min(1.0, 1 - y / (H * max(nf, SPAN_MIN))))
        return r_end + (R0 - r_end) * u ** k
    return fn

def ramp_today(r):
    return 0.5 + 0.1 * r

def ramp_thin(r):
    # même largeur au pied, plus étroite en haut
    return 0.3 + 0.14 * r

OPTIONS = [
    ('Aujourd’hui', shape(1.45, 1.4), ramp_today),
    ('A · plus fin', shape(0.9, 1.4), ramp_today),
    ('B · fin, rampe affinée', shape(0.7, 1.25), ramp_thin),
    ('C · aiguille', shape(0.4, 1.0), ramp_thin),
]
PX = 8
COL_W = 150
FLOORS = (8, 15, 30)
W = COL_W * len(OPTIONS) * len(FLOORS) + 30 * (len(FLOORS) + 1)
TOP = 60
GROUND = TOP + int(30 * H * PX) + 20
img = Image.new('RGB', (W, GROUND + 70), '#F6EBDD')
d = ImageDraw.Draw(img)
f = ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', 16)
fs = ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', 12)
x0 = 30
for nf in FLOORS:
    d.text((x0, 16), f'{nf} étages', fill='#5E4E3B', font=f)
    for name, fn, rw in OPTIONS:
        cx = x0 + COL_W // 2
        for i in range(nf):
            y0, y1 = i * H, (i + 1) * H
            r = fn(y0, nf)
            ramp = rw(r)
            top, bot = GROUND - y1 * PX, GROUND - y0 * PX
            d.rectangle([cx - (r + ramp) * PX, top + H * PX * 0.55, cx + (r + ramp) * PX, bot], fill='#E3C49A')
            d.rectangle([cx - r * PX, top, cx + r * PX, bot], fill='#C98F57' if i % 2 else '#D19C66')
        rt = fn(nf * H, nf)
        d.text((cx - 68, GROUND + 14), name, fill='#2E2216', font=fs)
        d.text((cx - 68, GROUND + 30), f'base 9,6 m · sommet {2 * rt:.1f} m'.replace('.', ','), fill='#5E4E3B', font=fs)
        x0 += COL_W
    x0 += 30
d.line([(0, GROUND), (W, GROUND)], fill='#A07A50', width=2)
img.save('silhouettes.png')
