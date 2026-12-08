# Silhouettes de la tour vue de côté, à 12 et 30 étages : aujourd'hui, et deux façons d'élargir la base
# en gardant le diamètre du sommet d'aujourd'hui (2,9 m). Rendu : silhouettes.png.
import math
from PIL import Image, ImageDraw, ImageFont

H = 1.7
SOFT = 0.8
R_END = 1.45     # rayon du sommet d'aujourd'hui
R_BASE = 4.8     # base élargie (l'emprise de 5 cases laisse 6,25 m de rayon)
HALF = 2.5 * 2.5

def today(y, nf):
    n = (3.6 - R_END) / 0.46
    return R_END + 0.46 * SOFT * math.log1p(math.exp((n - y / H) / SOFT))

def fixed(y, nf, span=30):
    # une pente fixe : elle met 30 étages à rejoindre le rayon du sommet, puis la colonne
    slope = (R_BASE - R_END) / span
    n = (R_BASE - R_END) / slope
    return R_END + slope * SOFT * math.log1p(math.exp((n - y / H) / SOFT))

def follows(y, nf):
    # la pente suit la tour : toujours de la base élargie au sommet d'aujourd'hui, en se creusant un peu
    t = min(1.0, y / (nf * H))
    return R_END + (R_BASE - R_END) * (1 - t) ** 1.4

OPTIONS = [
    ('Aujourd’hui', today),
    ('1 · pente fixe sur 30 étages', fixed),
    ('2 · la pente suit la tour', follows),
]
PX = 9
COL_W = 165
FLOORS = (12, 30)
W = COL_W * len(OPTIONS) * len(FLOORS) + 90
TOP = 70
GROUND = TOP + int(30 * H * PX) + 20
img = Image.new('RGB', (W, GROUND + 70), '#F6EBDD')
d = ImageDraw.Draw(img)
f = ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', 15)
fs = ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', 12)
x0 = 30
for nf in FLOORS:
    d.text((x0, 18), f'{nf} étages', fill='#5E4E3B', font=f)
    for name, fn in OPTIONS:
        cx = x0 + COL_W // 2
        d.line([(cx - HALF * PX, GROUND + 4), (cx + HALF * PX, GROUND + 4)], fill='#C9A777', width=3)
        for i in range(nf):
            y0, y1 = i * H, (i + 1) * H
            r = fn(y0, nf)
            ramp = 0.5 + 0.1 * r
            top, bot = GROUND - y1 * PX, GROUND - y0 * PX
            d.rectangle([cx - (r + ramp) * PX, top + H * PX * 0.55, cx + (r + ramp) * PX, bot], fill='#E3C49A')
            d.rectangle([cx - r * PX, top, cx + r * PX, bot], fill='#C98F57' if i % 2 else '#D19C66')
        rt = fn((nf - 1) * H, nf)
        hx = cx + HALF * PX + 2
        d.rectangle([hx, GROUND - 2.6 * PX, hx + 2.2 * PX, GROUND], fill='#B98A5E')
        d.text((cx - 70, GROUND + 14), name, fill='#2E2216', font=fs)
        d.text((cx - 70, GROUND + 30), f'base {2 * fn(0, nf):.1f} m · sommet {2 * rt:.1f} m', fill='#5E4E3B', font=fs)
        x0 += COL_W
    x0 += 30
d.line([(0, GROUND), (W, GROUND)], fill='#A07A50', width=2)
img.save('silhouettes.png')
