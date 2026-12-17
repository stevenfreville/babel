"""Le bruit du sol qui reverdit (game/textures/ground_noise.png), lu par game/shaders/city.gdshader.

Calculé une fois ici plutôt qu'à chaque pixel sur le téléphone. La tuile se répète sans couture (24 m de côté).
- rouge : où pousse l'herbe, des plaques de 1 à 8 m. Nivelé : la part du sol sous une valeur v est v, donc une
  couverture de 0,3 (Greening.ROWS) donne bien 30 % d'herbe ;
- vert : la terre craquelée, la distance au bord d'une cellule (0 sur la craquelure) ;
- bleu : un grain fin, les brins.

python tools/sol_verdure_texture.py, puis laisser Godot importer (compress/mode=0, mipmaps).
"""
import numpy as np
from PIL import Image

N = 512
TILE = 24.0          # en mètres (GREEN_TILE dans city.gdshader)
rng = np.random.default_rng(12)


def value_noise(x, y, cells, seed):
    """Un bruit lisse sur une grille de `cells` cases qui se referme sur elle-même. x, y : de 0 à 1."""
    g = np.random.default_rng(seed).random((cells, cells))
    u, v = x * cells, y * cells
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    f, h = u - i, v - j
    f, h = f * f * f * (f * (f * 6 - 15) + 10), h * h * h * (h * (h * 6 - 15) + 10)
    at = lambda a, b: g[b % cells, a % cells]
    return (at(i, j) * (1 - f) + at(i + 1, j) * f) * (1 - h) + (at(i, j + 1) * (1 - f) + at(i + 1, j + 1) * f) * h


def level(a):
    """La même image, ses valeurs réparties également de 0 à 1."""
    order = np.argsort(a, axis=None)
    out = np.empty(a.size)
    out[order] = np.linspace(0.0, 1.0, a.size)
    return out.reshape(a.shape)


x, y = np.meshgrid((np.arange(N) + 0.5) / N, (np.arange(N) + 0.5) / N)
# Les plaques : quatre tailles, tordues par un autre bruit (sans lui, on lirait la grille).
wx = (value_noise(x, y, 7, 1) - 0.5) * 0.13 + (value_noise(x, y, 17, 2) - 0.5) * 0.03
wy = (value_noise(x, y, 7, 3) - 0.5) * 0.13 + (value_noise(x, y, 17, 4) - 0.5) * 0.03
patches = (value_noise(x + wx, y + wy, 5, 5) * 0.42 + value_noise(x + wx, y + wy, 11, 6) * 0.3
           + value_noise(x + wx, y + wy, 29, 7) * 0.16 + value_noise(x, y, 73, 8) * 0.12)
# Les craquelures : des cellules de 1,3 m, aux bords un peu tordus.
CELLS = 18
pts = rng.random((CELLS, CELLS, 2)) * 0.72 + 0.14
cx = (x + (value_noise(x, y, 23, 9) - 0.5) * 0.012) * CELLS
cy = (y + (value_noise(x, y, 23, 10) - 0.5) * 0.012) * CELLS
i, j = np.floor(cx).astype(int), np.floor(cy).astype(int)
dist = []
for dj in (-2, -1, 0, 1, 2):
    for di in (-2, -1, 0, 1, 2):
        p = pts[(j + dj) % CELLS, (i + di) % CELLS]
        dist.append(np.hypot(i + di + p[..., 0] - cx, j + dj + p[..., 1] - cy))
dist = np.sort(np.stack(dist), axis=0)
cracks = np.clip((dist[1] - dist[0]) * 2.0, 0, 1)
blades = level(value_noise(x, y, 128, 11) * 0.6 + value_noise(x, y, 60, 12) * 0.4)
img = np.stack([level(patches), cracks, blades], axis=-1)
Image.fromarray((img * 255 + 0.5).astype(np.uint8)).save('game/textures/ground_noise.png')
print('game/textures/ground_noise.png')
