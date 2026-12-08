"""Prépare une image générée sur fond noir uni (feu, braises, éclair) : ce qui brille par lui-même.

Usage : python tools/key-black.py <entrée.jpg> <sortie.png> [--max 768] [--floor 0.03]

Pas de canal alpha : sur fond noir, la couleur est déjà « prémultipliée ». Le shader (fire_card) l'ajoute
à l'image et en tire sa couverture (le plus fort des trois canaux). On recadre sur ce qui brille, on écrase
le bruit du fond sous --floor à zéro et on réduit le plus grand côté à --max.
"""
import argparse
import numpy as np
from PIL import Image

ap = argparse.ArgumentParser()
ap.add_argument('src')
ap.add_argument('dst')
ap.add_argument('--max', type=int, default=768)
ap.add_argument('--floor', type=float, default=0.03)
a = ap.parse_args()

im = np.asarray(Image.open(a.src).convert('RGB')).astype(np.float32) / 255.0
peak = im.max(axis=2)
# Le fond noir d'un JPEG n'est jamais tout à fait noir : on le retire en douceur.
k = np.clip((peak - a.floor) / max(1e-3, 1.0 - a.floor), 0.0, 1.0) / np.maximum(peak, 1e-3)
im = im * np.minimum(k, 1.0)[..., None] * (peak > a.floor)[..., None]
ys, xs = np.where(im.max(axis=2) > 0.01)
m = 8
y0, y1 = max(ys.min() - m, 0), min(ys.max() + m, im.shape[0])
x0, x1 = max(xs.min() - m, 0), min(xs.max() + m, im.shape[1])
out = Image.fromarray((im[y0:y1, x0:x1] * 255 + 0.5).astype(np.uint8), 'RGB')
s = a.max / max(out.size)
if s < 1:
    out = out.resize((round(out.width * s), round(out.height * s)), Image.LANCZOS)
out.save(a.dst)
print(a.dst, out.size)
