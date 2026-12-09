"""Assemble les rendus de tools/blender/vfx_sixway.py en deux planches de 8 x 8 images pour Godot.

  python tools/vfx_sixway_pack.py poussiere-seisme

Planche A (game/textures/vfx/<nom>-a.png) : rouge = éclairée de droite, vert = du dessus, bleu = de
derrière (contre-jour), alpha = la couverture. Planche B (<nom>-b.png) : gauche, dessous, devant, et la
couverture encore. Les valeurs (linéaires, enregistrées en sRGB : le shader les lit en source_color)
sont ramenées pour que le plus clair touche presque le blanc ; autour de la fumée, la couleur déborde un
peu (sinon le filtrage assombrit les bords).
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
NAME = sys.argv[1] if len(sys.argv) > 1 else "poussiere-seisme"
SRC = os.path.join(ROOT, "tools", "blender", "bakes", "vfx", NAME)
DST = os.path.join(ROOT, "game", "textures", "vfx")
GRID = 8
SIDES_A = ["droite", "dessus", "derriere"]
SIDES_B = ["gauche", "dessous", "devant"]


def to_linear(v):
    return np.where(v <= 0.04045, v / 12.92, ((v + 0.055) / 1.055) ** 2.4)


def to_srgb(v):
    return np.where(v <= 0.0031308, v * 12.92, 1.055 * np.power(np.maximum(v, 0), 1 / 2.4) - 0.055)


def load(k, side):
    """La lumière reçue (linéaire) et la couverture."""
    a = np.asarray(Image.open(os.path.join(SRC, f"{k:03d}_{side}.png")).convert("RGBA"), np.float32) / 255.0
    return to_linear(a[..., :3]).mean(axis=2), a[..., 3]


def bleed(chan, alpha, steps=6):
    """Étend les valeurs éclairées sur les pixels vides voisins."""
    c = Image.fromarray((chan * 255).astype(np.uint8))
    out = chan.copy()
    for _ in range(steps):
        c = c.filter(ImageFilter.MaxFilter(3))
        grown = np.asarray(c, np.float32) / 255.0
        out = np.where(alpha < 0.03, grown, out)
    return out


def main():
    frames = sorted({int(f[:3]) for f in os.listdir(SRC) if f.endswith(".png")})
    n = GRID * GRID
    if len(frames) < n:
        sys.exit(f"{len(frames)} images rendues, il en faut {n}")
    picks = [frames[round(i * (len(frames) - 1) / (n - 1))] for i in range(n)]
    lights = {}
    alphas = {}
    for k in picks:
        for side in SIDES_A + SIDES_B:
            lights[k, side], alphas[k] = load(k, side)
    # Le plus clair (au 99,7e centile, là où il y a de la fumée) touche presque le blanc.
    vals = np.concatenate([lights[key][alphas[key[0]] > 0.1] for key in lights])
    gain = 0.95 / max(np.percentile(vals, 99.7), 1e-3)
    size = next(iter(alphas.values())).shape[0]
    sheet_a = np.zeros((size * GRID, size * GRID, 4), np.float32)
    sheet_b = np.zeros_like(sheet_a)
    for i, k in enumerate(picks):
        y, x = (i // GRID) * size, (i % GRID) * size
        al = alphas[k]
        for sheet, sides in [(sheet_a, SIDES_A), (sheet_b, SIDES_B)]:
            for c, side in enumerate(sides):
                sheet[y:y + size, x:x + size, c] = bleed(to_srgb(np.clip(lights[k, side] * gain, 0, 1)), al)
            sheet[y:y + size, x:x + size, 3] = al
    os.makedirs(DST, exist_ok=True)
    for sheet, suffix in [(sheet_a, "a"), (sheet_b, "b")]:
        path = os.path.join(DST, f"{NAME}-{suffix}.png")
        Image.fromarray((np.clip(sheet, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(path, optimize=True)
        print(path)
    print(f"gain {gain:.3f}, {n} images de {size} px")


main()
