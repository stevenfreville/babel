# L'image du splash natif : la tour au trait doré. L'écran de chargement (src/ui/LoadingView.tsx) affiche la
# même image, à la même taille (150 dp) et au même endroit : le passage de l'un à l'autre ne se voit pas.
# La tour est celle de l'icône de l'appli (assets/icon.png, choisie le 2026-12-09) : quatre gradins à arcades
# et une cabane, dessinés sur une grille 0..24 centrée dans le carré. Les arcades ont un trait plus fin.
# Source de l'icône et de ses calques Android : art/ui/icone-logo/gen.py (mêmes cotes que TOUR ci-dessous).
#
#   python scripts/splash-tour.py      écrit assets/splash-tour.png (la tour)
#                                      et assets/splash-tour-glow.png (sa lueur seule, qui respire au chargement)

import math
import os

from PIL import Image, ImageDraw, ImageFilter

# Les cotes de l'icône, en pixels sur 1024 : (bas, haut, demi-largeur en bas, en haut, nombre d'arcades)
TOUR = [(800, 665, 206, 196, 4), (665, 545, 160, 151, 3), (545, 440, 118, 111, 3), (440, 352, 80, 75, 2)]
CABANE = (352, 292, 34)
SOL = 280                  # demi-longueur du trait de sol
ARCHE = 13                 # rayon d'une arcade
PAR_UNITE = 36             # pixels de l'icône par unité de la grille
CENTRE_Y = (CABANE[1] + 800) / 2
ASSETS = os.path.join(os.path.dirname(__file__), '..', 'assets')
PX = 1200                  # le carré final, en pixels (xxxhdpi : 150 dp x 4 = 600, on garde de la marge)
SS = 3                     # suréchantillonnage, pour des bords lisses
UNIT = PX * SS / 24        # pixels par unité de la grille

LINE = (0xEA, 0xB9, 0x7A)  # NIGHT.icon
GLOW = (0xF2, 0xBE, 0x6E)  # NIGHT.iconGlow
STROKE = 0.6               # le trait net, en unités
FIN = 0.62                 # les arcades, en part du trait
HALO = [(1.0, 0.10), (0.5, 0.22)]  # les deux traits larges et pâles dessous : (épaisseur, opacité)
BLOOM = [(1.8, 0.14, 0.5), (0.9, 0.28, 0.25)]  # la lueur qui respire : (épaisseur, opacité, flou), en unités


def g(x, y):
    """Un point de l'icône (1024 px) sur la grille 0..24."""
    return 12 + (x - 512) / PAR_UNITE, 12 + (y - CENTRE_Y) / PAR_UNITE


def tower():
    """Les traits de la tour : (murs, rebords, cabane et sol), puis (arcades)."""
    walls, arches = [[g(512 - SOL, 800), g(512 + SOL, 800)]], []
    for yb, yh, lb, lh, n in TOUR:
        walls.append([g(512 - lb, yb), g(512 - lh, yh), g(512 + lh, yh), g(512 + lb, yb)])
        step, h = (lb + lh) / n, (yb - yh) * 0.46
        for k in range(n):
            cx = 512 - (n - 1) * step / 2 + k * step
            y0 = yb - h + ARCHE
            arc = [g(cx + ARCHE * math.cos(t), y0 + ARCHE * math.sin(t))
                   for t in (math.pi + math.pi * i / 12 for i in range(13))]
            arches.append([g(cx - ARCHE, yb)] + arc + [g(cx + ARCHE, yb)])
    yb, yh, w = CABANE
    walls.append([g(512 - w, yb), g(512 - w, yh), g(512 + w, yh), g(512 + w, yb)])
    return walls, arches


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
    walls, arches = tower()
    lines = walls + arches
    size = PX * SS
    # la tour : le trait net sur son halo, adouci comme la lueur du kit
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    for width, alpha in HALO:
        halo = stroke(lines, STROKE + width, GLOW, alpha).filter(ImageFilter.GaussianBlur(UNIT * 0.15))
        img = Image.alpha_composite(img, halo)
    img = Image.alpha_composite(img, stroke(walls, STROKE, LINE, 1.0))
    img = Image.alpha_composite(img, stroke(arches, STROKE * FIN, LINE, 0.9))
    save(img, 'splash-tour.png')
    # la lueur seule, large et floue
    glow = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    for width, alpha, blur in BLOOM:
        glow = Image.alpha_composite(glow, stroke(lines, STROKE + width, GLOW, alpha).filter(ImageFilter.GaussianBlur(UNIT * blur)))
    save(glow, 'splash-tour-glow.png')


if __name__ == '__main__':
    main()
