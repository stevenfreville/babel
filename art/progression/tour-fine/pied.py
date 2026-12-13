# Le pied de la tour à 100 étages : aujourd'hui la pente est étalée sur toute la hauteur, donc les premiers
# étages ont presque la même largeur (capture 5 du store). Avec un pied évasé, les premiers étages
# rétrécissent nettement quelle que soit la hauteur, puis la tour s'affine jusqu'à un sommet fin.
# Rendu : pied.png (tours entières à 15 et 30 étages, et les 12 premiers étages d'une tour de 100).
from PIL import Image, ImageDraw, ImageFont

H = 1.7
R0 = 4.8
SPAN_MIN = 6

def today(y, nf):
    u = max(0.0, min(1.0, 1 - y / (H * max(nf, SPAN_MIN))))
    return 1.45 + (R0 - 1.45) * u ** 1.4

def b(y, nf):
    u = max(0.0, min(1.0, 1 - y / (H * max(nf, SPAN_MIN))))
    return 0.7 + (R0 - 0.7) * u ** 1.25

FLARE = 1.3      # ce que le pied gagne en rayon
FOOT = 6         # sur combien d'étages il se resserre
def flared(y, nf):
    span = H * max(nf, SPAN_MIN)
    u = max(0.0, min(1.0, 1 - y / span))
    foot = FOOT * H * min(1.0, max(nf, SPAN_MIN) / 15)   # une petite tour a un petit pied
    f = max(0.0, 1 - y / foot) ** 2
    return 0.7 + (R0 - FLARE - 0.7) * u ** 1.1 + FLARE * f

def ramp_today(r):
    return 0.5 + 0.1 * r

def ramp_thin(r):
    return 0.3 + 0.14 * r

OPTIONS = [
    ('Aujourd’hui', today, ramp_today),
    ('B · fin, rampe affinée', b, ramp_thin),
    ('B + pied évasé', flared, ramp_thin),
]
PX = 8
COL_W = 150
VIEWS = [(15, 15, '15 étages'), (30, 30, '30 étages'), (100, 12, '100 étages : les 12 premiers')]
W = COL_W * len(OPTIONS) * len(VIEWS) + 30 * (len(VIEWS) + 1)
TOP = 60
GROUND = TOP + int(30 * H * PX) + 20
img = Image.new('RGB', (W, GROUND + 70), '#F6EBDD')
d = ImageDraw.Draw(img)
f = ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', 16)
fs = ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', 12)
x0 = 30
for nf, shown, title in VIEWS:
    d.text((x0, 16), title, fill='#5E4E3B', font=f)
    for name, fn, rw in OPTIONS:
        cx = x0 + COL_W // 2
        for i in range(shown):
            y0, y1 = i * H, (i + 1) * H
            r = fn(y0, nf)
            ramp = rw(r)
            top, bot = GROUND - y1 * PX, GROUND - y0 * PX
            d.rectangle([cx - (r + ramp) * PX, top + H * PX * 0.55, cx + (r + ramp) * PX, bot], fill='#E3C49A')
            d.rectangle([cx - r * PX, top, cx + r * PX, bot], fill='#C98F57' if i % 2 else '#D19C66')
        d.text((cx - 68, GROUND + 14), name, fill='#2E2216', font=fs)
        if shown < nf:
            msg = f'1er {2 * fn(0, nf):.1f} m · 6e {2 * fn(5 * H, nf):.1f} m'
        else:
            msg = f'base {2 * fn(0, nf):.1f} m · sommet {2 * fn(nf * H, nf):.1f} m'
        d.text((cx - 68, GROUND + 30), msg.replace('.', ','), fill='#5E4E3B', font=fs)
        x0 += COL_W
    x0 += 30
d.line([(0, GROUND), (W, GROUND)], fill='#A07A50', width=2)
img.save('pied.png')
