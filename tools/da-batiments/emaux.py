"""Recolore l'émail bleu d'une maquette « Babylone émaillée » pour montrer les couleurs au choix du joueur.

Usage : python tools/da-batiments/emaux.py <image> <dossier de sortie> [--par-batiment]
Le masque prend les pixels bleu-violet (teinte 240 à 290°). L'or, l'argile et l'eau ne bougent pas.
"""
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage

# nom, teinte en degrés, facteur de saturation, facteur de clarté
EMAUX = [
    ("lapis", None, 1.0, 1.0),
    ("turquoise", 176, 1.05, 1.22),
    ("jade", 128, 0.80, 1.10),
    ("grenat", 4, 1.45, 1.42),
    ("amethyste", 322, 0.95, 1.22),
    ("ivoire", 40, 0.50, 1.80),
]


def step(x, a, b):
    return np.clip((x - a) / (b - a), 0, 1)


def masque(rgb):
    """Sous la lumière dorée, le lapis de la maquette tire sur le violet : teinte 240 à 290°."""
    hsv = np.asarray(Image.fromarray((rgb * 255).round().astype("uint8")).convert("HSV")).astype(float)
    h, s, v = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255, hsv[..., 2] / 255
    m = step(h, 232, 240) * (1 - step(h, 292, 300)) * step(s, 0.12, 0.22)
    return ndimage.gaussian_filter(m, 0.8), h, s, v


def teinter(rgb, m, h, s, v, email):
    _, th, ks, kv = email
    if th is None:
        return rgb
    hsv = np.stack([np.full_like(h, th * 255 / 360), np.clip(s * ks, 0, 1) * 255, np.clip(v * kv, 0, 1) * 255], -1)
    out = np.asarray(Image.fromarray(hsv.round().astype("uint8"), "HSV").convert("RGB")).astype(float) / 255
    return rgb * (1 - m[..., None]) + out * m[..., None]


def main():
    src, outdir = sys.argv[1], sys.argv[2]
    os.makedirs(outdir, exist_ok=True)
    base = os.path.splitext(os.path.basename(src))[0]
    rgb = np.asarray(Image.open(src).convert("RGB")).astype(float) / 255
    m, h, s, v = masque(rgb)
    print("part d'émail : %.1f %%" % (100 * (m > 0.5).mean()))
    if "--par-batiment" in sys.argv:
        # Un émail par bâtiment : les taches bleues proches forment un bâtiment.
        blobs, n = ndimage.label(ndimage.binary_dilation(m > 0.4, iterations=14))
        out = rgb.copy()
        order = [1, 3, 2, 4, 0, 5]
        for k in range(1, n + 1):
            part = np.where(blobs == k, m, 0)
            out = teinter(out, part, h, s, v, EMAUX[order[k % len(order)]])
        Image.fromarray((out * 255).round().astype("uint8")).save(os.path.join(outdir, base + "-melange.jpg"), quality=86)
        print(n, "bâtiments")
        return
    for email in EMAUX:
        out = teinter(rgb, m, h, s, v, email)
        im = Image.fromarray((np.clip(out, 0, 1) * 255).round().astype("uint8"))
        im.thumbnail((1200, 1200), Image.LANCZOS)
        im.save(os.path.join(outdir, "%s-%s.jpg" % (base, email[0])), quality=84, optimize=True)
        print("ok", email[0])


main()
