"""La ceinture de la tour (Babylone émaillée) : un lion d'or sur des briques lapis, en une tuile qui se répète.

python tools/da-batiments/frise_tour.py <sortie.png>     (dans le jeu : textures/babylone_frise.png)
La tuile fait 1,5 m sur 0,75 m (Models.BAND_TILE et BAND_Y) : cinq briques de 0,30 m et cinq rangs de 0,13 m, à peu près
ceux des murs de tools/blender/famille.py. Le lapis et le lion sont ceux de tools/blender/babylone.py. Un rang d'or en
haut et en bas borde la ceinture. Rien de tiré au hasard à chaque fois : la graine est fixe.
"""
import os
import random
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
LAPIS = (0x3c, 0x44, 0x96)
OR = (0xc9, 0xa5, 0x5c)
W, H = 512, 256
COLS = 5

HAUTS = [18, 44, 44, 44, 44, 44, 18]       # un rang d'or mince, cinq rangs de lapis, un rang d'or mince

rnd = random.Random(7)
im = Image.new("RGB", (W, H))
d = ImageDraw.Draw(im)
bw = W / COLS
y = 0
for r, bh in enumerate(HAUTS):
    base = OR if r in (0, len(HAUTS) - 1) else LAPIS
    joint = tuple(round(v * 0.6) for v in base)
    for c in range(-1, COLS + 1):
        k = 0.93 + 0.14 * rnd.random()
        if c in (-1, COLS - 1) and r % 2:       # la brique à cheval sur le bord : la même des deux côtés
            k = 0.93 + 0.14 * random.Random(100 + r).random()
        x0 = (c + (0.5 if r % 2 else 0.0)) * bw
        d.rectangle([x0, y, x0 + bw, y + bh], fill=tuple(round(v * k) for v in base))
        d.line([x0, y, x0, y + bh], fill=joint, width=2)
    d.line([0, y, W, y], fill=joint, width=2)
    y += bh
mince = im
lion = Image.open(os.path.join(HERE, "..", "blender", "babylone_lion.png")).convert("RGBA")
lw = round(W * 0.66)                       # un lion d'un mètre sur une tuile d'un mètre cinquante
lion = lion.resize((lw, round(lw * lion.height / lion.width)), Image.LANCZOS)
out = mince.convert("RGBA")
out.alpha_composite(lion, ((W - lw) // 2, (H - lion.height) // 2 + 2))
out.convert("RGB").save(sys.argv[1])
print("ok", sys.argv[1], out.size)
