# L'image du splash natif : la tour au trait doré. L'écran de chargement (src/ui/LoadingView.tsx) affiche la
# même image, à la même taille (150 dp) et au même endroit : le passage de l'un à l'autre ne se voit pas.
# Le carré couvre la grille 0..24 de l'icône « tour » (src/ui/kit/Icon.tsx).
#
#   python scripts/splash-tour.py      écrit assets/splash-tour.png (la tour)
#                                      et assets/splash-tour-glow.png (sa lueur seule, qui respire au chargement)

import os
import re

from PIL import Image, ImageDraw, ImageFilter

PATH = 'M5 20h14M7.5 20l1-5h7l1 5M9 15l.7-4h4.6l.7 4M10 11l.5-4h3l.5 4M11 7V4h2v3'
ASSETS = os.path.join(os.path.dirname(__file__), '..', 'assets')
PX = 1200                  # le carré final, en pixels (xxxhdpi : 150 dp x 4 = 600, on garde de la marge)
SS = 3                     # suréchantillonnage, pour des bords lisses
UNIT = PX * SS / 24        # pixels par unité de la grille

LINE = (0xEA, 0xB9, 0x7A)  # NIGHT.icon
GLOW = (0xF2, 0xBE, 0x6E)  # NIGHT.iconGlow
STROKE = 0.5               # le trait net, en unités
HALO = [(2.0, 0.10), (1.1, 0.22)]  # les deux traits larges et pâles dessous : (épaisseur, opacité)
BLOOM = [(3.4, 0.16, 0.7), (1.6, 0.3, 0.35)]  # la lueur qui respire : (épaisseur, opacité, flou), en unités


def polylines(d):
    """Les traits du chemin SVG (M, L, H, V en absolu ou relatif), en listes de points."""
    out, cur, x, y = [], [], 0.0, 0.0
    for cmd, args in re.findall(r'([MLHVmlhv])([^MLHVmlhv]*)', d):
        nums = [float(n) for n in re.findall(r'-?\d*\.?\d+', args)]
        if cmd in 'Mm':
            if len(cur) > 1:
                out.append(cur)
            x, y = (x + nums[0], y + nums[1]) if cmd == 'm' else (nums[0], nums[1])
            cur = [(x, y)]
            nums = nums[2:]
            cmd = 'l' if cmd == 'm' else 'L'
        if cmd in 'Ll':
            for k in range(0, len(nums), 2):
                x, y = (x + nums[k], y + nums[k + 1]) if cmd == 'l' else (nums[k], nums[k + 1])
                cur.append((x, y))
        elif cmd in 'Hh':
            for n in nums:
                x = x + n if cmd == 'h' else n
                cur.append((x, y))
        elif cmd in 'Vv':
            for n in nums:
                y = y + n if cmd == 'v' else n
                cur.append((x, y))
    if len(cur) > 1:
        out.append(cur)
    return out


def stroke(lines, width, color, alpha):
    """Un calque : les traits à bouts et jointures ronds."""
    size = PX * SS
    layer = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    w = width * UNIT
    fill = color + (round(255 * alpha),)
    for pts in lines:
        p = [(px * UNIT, py * UNIT) for px, py in pts]
        draw.line(p, fill=fill, width=round(w), joint='curve')
        for cx, cy in p:
            draw.ellipse((cx - w / 2, cy - w / 2, cx + w / 2, cy + w / 2), fill=fill)
    return layer


def save(img, name):
    out = os.path.normpath(os.path.join(ASSETS, name))
    img.resize((PX, PX), Image.LANCZOS).save(out)
    print(f'{out} ({PX} px)')


def main():
    lines = polylines(PATH)
    size = PX * SS
    # la tour : le trait net sur son halo, adouci comme la lueur du kit
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    for width, alpha in HALO:
        halo = stroke(lines, STROKE + width, GLOW, alpha).filter(ImageFilter.GaussianBlur(UNIT * 0.15))
        img = Image.alpha_composite(img, halo)
    img = Image.alpha_composite(img, stroke(lines, STROKE, LINE, 1.0))
    save(img, 'splash-tour.png')
    # la lueur seule, large et floue
    glow = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    for width, alpha, blur in BLOOM:
        glow = Image.alpha_composite(glow, stroke(lines, STROKE + width, GLOW, alpha).filter(ImageFilter.GaussianBlur(UNIT * blur)))
    save(glow, 'splash-tour-glow.png')


if __name__ == '__main__':
    main()
