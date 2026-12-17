"""La page des récompenses visuelles : python art/progression/recompenses/page.py (images réduites + index.html)."""
import pathlib
from PIL import Image
R = pathlib.Path(__file__).resolve().parent
I = R / 'page' / 'img'
I.mkdir(parents=True, exist_ok=True)


def pose(src, nom, w, q=84):
    im = Image.open(R / src).convert('RGB')
    im.resize((w, round(im.height * w / im.width)), Image.LANCZOS).save(I / nom, quality=q, optimize=True)


pose('src/etage-0.png', 'depart.jpg', 720)
for n in 'abcm':
    for k in (1, 2, 3):
        pose(f'out/{n}-{k}.jpg', f'{n}{k}.jpg', 720)
for e in range(11):
    pose(f'aujourdhui/marche-{e:02d}.jpg', f'j{e:02d}.jpg', 540, 80)
pose('src/fontaine-aujourdhui.png', 'f0.jpg', 1000)
pose('out/fontaine-neuve.jpg', 'f1.jpg', 1000)
