"""La page « âges + verdure » : python art/progression/recompenses/page_ages.py <dossier des vues du jeu>
(moteur/finals.py et moteur/pres.py). Sans dossier, repart des images gardées dans out/v2. index.html est à la main."""
import pathlib
import sys
from PIL import Image
R = pathlib.Path(__file__).resolve().parent
V = R / 'out' / 'v2'
I = R / 'page-ages' / 'img'
I.mkdir(parents=True, exist_ok=True)
F = (0, 1, 3, 7, 12, 16, 22, 30, 45, 60, 80, 100)
VUES = [('fin', f'e{n:03d}') for n in F] + [('plans', f'h{n:03d}') for n in (16, 30, 60)] + \
       [('pres', f'{k}{n:03d}') for k in 'fg' for n in (7, 22, 60)] + [('pres', 't100')]
if len(sys.argv) > 1:
    for d, n in VUES:
        Image.open(pathlib.Path(sys.argv[1]) / d / f'{n}.png').convert('RGB').save(V / f'{n}.jpg', quality=90)


def pose(src, out, w):
    im = Image.open(V / f'{src}.jpg')
    im.resize((w, round(im.height * w / im.width)), Image.LANCZOS).save(I / f'{out}.jpg', quality=84, optimize=True)


for n in F:
    pose(f'e{n:03d}', f's{n:03d}', 1000)
    pose(f'e{n:03d}', f't{n:03d}', 300)
for n in (16, 30, 60):
    pose(f'h{n:03d}', f'plan{n:03d}', 1080)
for k, nom in (('f', 'fontaine'), ('g', 'porte')):
    for n in (7, 22, 60):
        pose(f'{k}{n:03d}', f'{nom}{n:03d}', 800)
