"""Découpe les icônes des planches Gemini (fond magenta) en PNG transparents.

Usage : python tools/cut-icons.py [nom ...]
Lit art/ui/planches/*.jpg et écrit game/ui/icons/<nom>.png (256 x 256), et la copie de l'appli
app/assets/icons/<nom>.png (144 x 144). Avec des noms, ne refait que ces icônes.
Chaque icône est repérée par la tache la plus proche du point donné ci-dessous
(coordonnées dans l'image d'origine, 2048 x 2048). Le texte parasite est ignoré.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "ui", "planches")
OUT = os.path.join(ROOT, "game", "ui", "icons")
APP = os.path.join(ROOT, "app", "assets", "icons")
SIZE = 256
APP_SIZE = 144

# Nom de l'icône : centre approximatif sur la planche (x, y en pixels d'origine).
SHEETS = {
    "planche-etat": {
        "nourriture": (286, 371), "briques": (779, 371), "bitume": (1251, 360), "cuivre": (1760, 366),
        "population": (292, 1007), "etage": (1251, 986), "menace": (1760, 986),
        "solidite": (1267, 1611), "temps": (1754, 1601),
    },
    "planche-batiments": {
        "maison": (313, 360), "ferme": (1023, 382), "briqueterie": (1749, 360),
        "puits": (323, 986), "mine": (1018, 986), "grenier": (1738, 986),
        "entrepot": (350, 1611), "loge": (1023, 1611), "parcelle": (1749, 1643),
    },
    "planche-v1": {
        "bois": (341, 341), "marbre": (1024, 350),
        "maison-brique": (341, 1001), "villa": (1024, 1001),
        "palais": (341, 1684), "ruine": (1024, 1684), "chantier": (1707, 1684),
    },
    "planche-actions": {
        "batir": (297, 360), "peuple": (779, 360), "tour": (1267, 360),
        "batisseur": (297, 996), "pretre": (779, 996), "evacuer": (1267, 996),
        "renforcer": (297, 1632), "demolir": (779, 1632), "voir": (1267, 1632),
    },
    # Scierie et carrière refaites (Steven, 8 décembre) : la n° 2 de la planche, et la fosse n° 5
    # avec la grue de la n° 9, redessinée à part.
    "planche-scierie-carriere": {"scierie": (1018, 350)},
    "planche-carriere-grue": {"carriere": (530, 500)},
}

# Force du nettoyage du reflet magenta sur les bords (voir unmix) : plus bas, plus fort.
# Le marbre blanc gardait un liseré rose avec la valeur par défaut.
SPILL = {"planche-carriere-grue": 0.0}


def alpha_from_magenta(rgb: np.ndarray) -> np.ndarray:
    """Part de l'icône dans chaque pixel : 1 sur l'objet, 0 sur le magenta."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    m = np.minimum(r, b) - g          # force du magenta : ~255 sur le fond
    return 1.0 - np.clip((m - 60.0) / (150.0 - 60.0), 0.0, 1.0)


def unmix(rgb: np.ndarray, a: np.ndarray, spill_from: float = 30.0) -> np.ndarray:
    """Retire le magenta mélangé dans les bords à demi transparents."""
    key = np.array([255.0, 0.0, 255.0])
    a3 = np.maximum(a, 0.05)[..., None]
    f = (rgb - (1.0 - a3) * key) / a3
    f = np.clip(f, 0, 255)
    # Reste de reflet magenta sur l'objet : on ramène rouge et bleu près du vert.
    g = f[..., 1:2]
    spill = np.clip(np.minimum(f[..., 0:1], f[..., 2:3]) - g - spill_from, 0, None)
    f[..., 0:1] -= spill
    f[..., 2:3] -= spill
    return np.clip(f, 0, 255)


def blobs(mask: np.ndarray):
    """Taches (boîtes englobantes) d'un masque, après un léger grossissement."""
    img = Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(21))
    grown = np.array(img) > 127
    seen = np.zeros_like(grown)
    h, w = grown.shape
    found = []
    for y0 in range(0, h, 4):
        for x0 in range(0, w, 4):
            if grown[y0, x0] and not seen[y0, x0]:
                stack = [(y0, x0)]
                seen[y0, x0] = True
                ys, xs = [], []
                while stack:
                    y, x = stack.pop()
                    ys.append(y)
                    xs.append(x)
                    for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                        if 0 <= ny < h and 0 <= nx < w and grown[ny, nx] and not seen[ny, nx]:
                            seen[ny, nx] = True
                            stack.append((ny, nx))
                found.append((min(xs), min(ys), max(xs) + 1, max(ys) + 1))
    # Le texte forme des taches basses et larges : on ne garde que les objets.
    return [bb for bb in found if bb[3] - bb[1] > 150 and bb[2] - bb[0] > 150]


def main() -> None:
    only = set(sys.argv[1:])
    os.makedirs(OUT, exist_ok=True)
    for sheet, icons in SHEETS.items():
        icons = {n: c for n, c in icons.items() if not only or n in only}
        if not icons:
            continue
        path = os.path.join(SRC, sheet + ".jpg")
        rgb = np.asarray(Image.open(path).convert("RGB")).astype(np.float64)
        a = alpha_from_magenta(rgb)
        boxes = blobs(a > 0.5)
        for name, (cx, cy) in icons.items():
            box = min(boxes, key=lambda bb: ((bb[0] + bb[2]) / 2 - cx) ** 2 + ((bb[1] + bb[3]) / 2 - cy) ** 2)
            x0, y0, x1, y1 = box
            sub_a = a[y0:y1, x0:x1]
            sub = unmix(rgb[y0:y1, x0:x1], sub_a, SPILL.get(sheet, 30.0))
            rgba = np.dstack([sub, sub_a * 255.0]).astype(np.uint8)
            icon = Image.fromarray(rgba, "RGBA")
            side = max(x1 - x0, y1 - y0)
            canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
            canvas.paste(icon, ((side - (x1 - x0)) // 2, (side - (y1 - y0)) // 2))
            canvas = canvas.resize((SIZE - 8, SIZE - 8), Image.LANCZOS)
            final = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
            final.paste(canvas, (4, 4))
            final.save(os.path.join(OUT, name + ".png"))
            if os.path.exists(os.path.join(APP, name + ".png")):
                final.resize((APP_SIZE, APP_SIZE), Image.LANCZOS).save(os.path.join(APP, name + ".png"))
            print(f"{name:12s} {box}")


if __name__ == "__main__":
    sys.exit(main())
