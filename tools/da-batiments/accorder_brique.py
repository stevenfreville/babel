"""Ramène la brique rouge des planches Gemini vers la terre cuite du kit (docs/da-batiments.md).

  python tools/da-batiments/accorder_brique.py entree.jpg sortie.jpg
Gemini peint la brique en rouge orangé même quand on lui donne la teinte. On ne touche qu'aux pixels nettement
plus rouges que l'argile (angle de teinte Lab sous 56°, saturation au-dessus de 30).
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from harmonize_texture import to_lab, to_rgb  # noqa: E402

src, dst = sys.argv[1:3]
lab = to_lab(np.asarray(Image.open(src).convert("RGB")).astype(np.float64) / 255)
c = np.hypot(lab[..., 1], lab[..., 2])
h = np.degrees(np.arctan2(lab[..., 2], lab[..., 1]))
k = np.clip((56 - h) / 6, 0, 1) * np.clip((c - 26) / 8, 0, 1) * (h > 20)
k = nd.gaussian_filter(k, 1.2)
turn = np.radians(np.clip(57 - h, 0, 14) * k)       # vers la teinte de l'argile
c2 = c * (1 - 0.24 * k)                              # moins saturée
h2 = np.radians(h) + turn
lab[..., 1], lab[..., 2] = c2 * np.cos(h2), c2 * np.sin(h2)
lab[..., 0] *= 1 - 0.03 * k
Image.fromarray((np.clip(to_rgb(lab), 0, 1) * 255 + 0.5).astype(np.uint8)).save(dst, quality=93)
print(f"{dst} : {100 * float((k > 0.5).mean()):.1f} % de pixels accordés")
