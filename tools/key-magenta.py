"""Détoure une image générée sur fond magenta uni (#FF00FF) : rend un PNG avec transparence.

Usage : python tools/key-magenta.py <entrée.jpg> <sortie.png> [--bottom 0.8] [--fade 0.08] [--max 1024] [--norm 0.9]

La matière est supposée grise (sans teinte) : un pixel est un mélange de gris et du magenta du fond,
d'où l'opacité a = 1 - (R+B)/2 - G rapporté au même écart sur le fond, et le gris rendu sans le magenta.
--bottom coupe l'image à cette hauteur (une bande de sol ajoutée par le modèle), --fade y fond le bas
de la matière sur cette part de la hauteur, --max réduit le plus grand côté, --norm éclaircit le gris
pour que le plus clair de la matière (9 pixels sur 10 en dessous) tombe à cette valeur : les images
sortent plus ou moins grises selon les générations, la teinte du jeu doit valoir pour toutes.
"""
import argparse
import numpy as np
from PIL import Image

ap = argparse.ArgumentParser()
ap.add_argument('src')
ap.add_argument('dst')
ap.add_argument('--bottom', type=float, default=1.0)
ap.add_argument('--fade', type=float, default=0.0)
ap.add_argument('--max', type=int, default=1024)
ap.add_argument('--norm', type=float, default=0.0)
a = ap.parse_args()

im = np.asarray(Image.open(a.src).convert('RGB')).astype(np.float32) / 255.0
h = int(im.shape[0] * a.bottom)
im = im[:h]
# Le fond : la médiane des bords du haut et des côtés.
edge = np.concatenate([im[:8].reshape(-1, 3), im[:, :8].reshape(-1, 3), im[:, -8:].reshape(-1, 3)])
bg = np.median(edge, axis=0)
gap = (bg[0] + bg[2]) / 2 - bg[1]
mag = ((im[..., 0] + im[..., 2]) / 2 - im[..., 1]) / gap
alpha = np.clip(1.0 - mag, 0.0, 1.0)
alpha = np.clip((alpha - 0.04) / 0.96, 0.0, 1.0)
grey = np.clip((im[..., 1] - (1.0 - alpha) * bg[1]) / np.maximum(alpha, 1e-3), 0.0, 1.0)
if a.norm > 0:
    solid = alpha > 0.6
    if solid.any():
        grey = np.clip(grey * a.norm / max(np.percentile(grey[solid], 90), 1e-3), 0.0, 1.0)
if a.fade > 0:
    rows = np.arange(h, dtype=np.float32)
    f = np.clip((h - rows) / (a.fade * h), 0.0, 1.0)
    alpha *= (f * f * (3 - 2 * f))[:, None]
# Recadre sur la matière, avec une marge.
ys, xs = np.where(alpha > 0.02)
m = 12
y0, y1 = max(ys.min() - m, 0), min(ys.max() + m, h)
x0, x1 = max(xs.min() - m, 0), min(xs.max() + m, im.shape[1])
rgba = np.dstack([grey, grey, grey, alpha])[y0:y1, x0:x1]
out = Image.fromarray((rgba * 255 + 0.5).astype(np.uint8), 'RGBA')
s = a.max / max(out.size)
if s < 1:
    out = out.resize((round(out.width * s), round(out.height * s)), Image.LANCZOS)
out.save(a.dst)
print(a.dst, out.size, 'fond', np.round(bg, 3))
