"""Les rendus d'un look vers les images de la page : python images.py <dossier des png> <dossier img> <look> [niveaux]
Chaque gros plan est rogné de 5 % et réduit à 560 px ; la vue de loin (-rang) à 900 px de large, recadrée en 16:9."""
import os
import sys

from PIL import Image

src, out, look = sys.argv[1], sys.argv[2], sys.argv[3]
levels = [int(q) for q in sys.argv[4].split(",")] if len(sys.argv) > 4 else [1, 2, 3, 5, 8]
os.makedirs(out, exist_ok=True)
for t in ("sawmill", "brickworks", "quarry"):
    for l in levels:
        f = f"{src}/{t}-{l}.png"
        if not os.path.exists(f):
            continue
        im = Image.open(f).convert("RGB")
        w, h = im.size
        m = int(w * 0.05)
        im.crop((m, m, w - m, h - m)).resize((560, 560), Image.LANCZOS).save(f"{out}/{look}-{t}-{l}.jpg", quality=86)
    f = f"{src}/{t}-rang.png"
    if os.path.exists(f):
        im = Image.open(f).convert("RGB")
        w, h = im.size
        hh = int(w * 9 / 16)
        top = (h - hh) // 2
        im.crop((0, top, w, top + hh)).resize((900, 506), Image.LANCZOS).save(f"{out}/{look}-{t}-loin.jpg", quality=86)
print("ok")
