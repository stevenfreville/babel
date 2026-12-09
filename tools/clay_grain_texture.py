"""Le grain de l'argile des bâtiments : game/textures/clay_grain.png, 256 x 256, qui se répète sans couture.

Lue par game/shaders/clay_grain.gdshaderinc, posée sur les murs en coordonnées monde (un carreau = 1,6 m).
Chaque canal tourne autour de 0,5 (neutre) :
  R  le grain de l'enduit, quelques centimètres ;
  G  des traînées verticales douces (l'enduit lessivé), étirées en hauteur ;
  B  de petits trous sombres et quelques éclats clairs, clairsemés.

    python tools/clay_grain_texture.py
"""
import numpy as np
from PIL import Image
from pathlib import Path

N = 256
rng = np.random.default_rng(7)
fy = np.fft.fftfreq(N)[:, None]
fx = np.fft.fftfreq(N)[None, :]


def blur(a, sx, sy=None):
    """Flou gaussien périodique (par FFT) : le résultat se répète sans couture."""
    sy = sx if sy is None else sy
    k = np.exp(-2 * (np.pi ** 2) * ((fx * sx) ** 2 + (fy * sy) ** 2))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * k))


def norm(a, spread):
    a = (a - a.mean()) / (a.std() + 1e-9)
    return np.clip(0.5 + a * spread, 0.0, 1.0)


# R : grain fin + des plaques de quelques centimètres, comme un enduit taloché (rond, sans direction).
grain = blur(rng.standard_normal((N, N)), 1.1) + 0.9 * blur(rng.standard_normal((N, N)), 5.0)
r = norm(grain, 0.17)

# G : traînées verticales, larges et douces (l'image a y vers le bas, les murs aussi en v). Larges :
# fines, elles faisaient du bois ou du velours côtelé.
streak = blur(rng.standard_normal((N, N)), 22.0, 70.0)
g = norm(streak, 0.17)

# B : trous et éclats, des points de 1 à 3 texels.
spots = blur(rng.standard_normal((N, N)), 1.3)
spots = (spots - spots.mean()) / spots.std()
b = np.full((N, N), 0.5)
b -= np.clip(spots - 2.3, 0, None) * 0.55     # trous sombres
b += np.clip(-spots - 2.7, 0, None) * 0.45    # éclats clairs, plus rares
b = blur(b - 0.5, 0.6) + 0.5
b = np.clip(b, 0.0, 1.0)

img = np.stack([r, g, b], axis=-1)
out = Path(__file__).resolve().parent.parent / "game" / "textures" / "clay_grain.png"
Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGB").save(out)
print(out, "R", r.mean().round(3), r.std().round(3), "G", g.std().round(3), "B", b.min().round(2), b.max().round(2))
