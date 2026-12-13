# Le pied évasé d'aujourd'hui (FLARE 1,3 qui s'efface en 6 étages, au carré) contre des pieds plus progressifs :
# le surplus FLARE * u^(étages / L) s'efface doucement, sur deux à trois fois L étages. Rendu : progressif.png.
from PIL import Image, ImageDraw, ImageFont

H = 1.7
R0 = 4.8
R_END = 0.7

def today(y, nf):
    span = max(nf, 6)
    u = max(0.0, min(1.0, 1 - y / (H * span)))
    foot = 6 * H * min(1.0, span / 15)
    f = max(0.0, 1 - y / foot)
    return R_END + (R0 - 1.3 - R_END) * u ** 1.1 + 1.3 * f * f

def soft(flare, L):
    def fn(y, nf):
        span = max(nf, 6)
        u = max(0.0, min(1.0, 1 - y / (H * span)))
        return R_END + (R0 - flare - R_END) * u ** 1.1 + flare * u ** (span / L)
    return fn

OPTIONS = [('Aujourd’hui', today), ('1 · L 6', soft(1.3, 6)), ('2 · L 8, plus large', soft(1.6, 8)), ('3 · L 10', soft(1.8, 10))]
PX = 7
COL_W = 140
VIEWS = [(15, 15, '15 étages'), (30, 30, '30 étages'), (100, 30, '100 étages : les 30 premiers')]
W = COL_W * len(OPTIONS) * len(VIEWS) + 30 * (len(VIEWS) + 1)
GROUND = 60 + int(30 * H * PX) + 20
img = Image.new('RGB', (W, GROUND + 70), '#F6EBDD')
d = ImageDraw.Draw(img)
f = ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', 16)
fs = ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', 12)
x0 = 30
for nf, shown, title in VIEWS:
    d.text((x0, 16), title, fill='#5E4E3B', font=f)
    for name, fn in OPTIONS:
        cx = x0 + COL_W // 2
        for i in range(shown):
            r = fn(i * H, nf)
            ramp = 0.38 + 0.125 * r
            top, bot = GROUND - (i + 1) * H * PX, GROUND - i * H * PX
            d.rectangle([cx - (r + ramp) * PX, top + H * PX * 0.55, cx + (r + ramp) * PX, bot], fill='#E3C49A')
            d.rectangle([cx - r * PX, top, cx + r * PX, bot], fill='#C98F57' if i % 2 else '#D19C66')
        d.text((cx - 62, GROUND + 14), name, fill='#2E2216', font=fs)
        steps = ' '.join(f'{2 * (fn(i * H, nf) - fn((i + 1) * H, nf)):.2f}' for i in range(0, 8, 2))
        d.text((cx - 62, GROUND + 30), steps.replace('.', ','), fill='#5E4E3B', font=fs)
        x0 += COL_W
    x0 += 30
d.line([(0, GROUND), (W, GROUND)], fill='#A07A50', width=2)
img.save('progressif.png')
