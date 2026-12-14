"""Le lion de la frise émaillée (Babylone émaillée) : détoure le lion généré sur fond magenta, le met à l'or du kit.

python tools/da-batiments/lion.py art/da-v2/lion-frise.jpg tools/blender/babylone_lion.png
La teinte du fond se mesure dans les coins. Le lion garde son relief (sa clarté), sa couleur devient l'or pâle
du kit, un peu plus chaud. Les pixels transparents gardent cet or : pas de liseré sombre au bord dans Blender.
"""
import sys

import numpy as np
from PIL import Image, ImageFilter

OR = np.array([0xd2, 0xad, 0x62], np.float32) / 255.0     # l'or du kit (#b89d65), plus clair et plus chaud
src, dst = sys.argv[1], sys.argv[2]
im = np.asarray(Image.open(src).convert("RGB")).astype(np.float32) / 255.0
h, w, _ = im.shape
fond = np.concatenate([im[:40, :40].reshape(-1, 3), im[-40:, -40:].reshape(-1, 3), im[:40, -40:].reshape(-1, 3)]).mean(0)
# Le fond est magenta (peu de vert, rouge et bleu forts), le lion ocre (peu de bleu) : la part de bleu les sépare.
bleu = im[..., 2] - im[..., 1]                 # fort sur le fond, faible ou négatif sur le lion
b0 = fond[2] - fond[1]
a = np.clip(1.0 - (bleu + 0.02) / (b0 * 0.55), 0.0, 1.0)
a = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))).astype(np.float32) / 255.0
a = np.clip((a - 0.35) / 0.4, 0.0, 1.0)
lum = im @ np.array([0.3, 0.55, 0.15], np.float32)
ref = np.percentile(lum[a > 0.9], 85)
k = np.clip(lum / ref, 0.45, 1.12)[..., None]
rgb = np.where(a[..., None] > 0.02, OR * k, OR * 0.9)
ys, xs = np.where(a > 0.5)
box = (xs.min() - 6, ys.min() - 6, xs.max() + 7, ys.max() + 7)
out = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), a]) * 255).astype(np.uint8), "RGBA").crop(box)
out = out.resize((512, round(512 * out.height / out.width)), Image.LANCZOS)
out.save(dst)
print("fond", (fond * 255).round(), "lion", out.size, "rapport", round(out.width / out.height, 3))
