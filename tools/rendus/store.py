"""Les rendus des captures du store et de la bannière : python tools/rendus/store.py [tourner] [poser]

tourner : rend les vues à 2x dans vues/store et vues/store-b (cités de cites.py).
poser   : les réduit et les range dans art/store/v2/src/ (JPEG), d'où art/store/v2/gen.py les prend.
"""
import json
import pathlib
import sys

from PIL import Image

from lib import D, NUIT, T, at, run, show

SRC = pathlib.Path(__file__).resolve().parents[2] / 'art/store/v2/src'

# nom du fichier dans src/, dossier de vues, vue, taille finale
POSES = [
    ('cite-matin.jpg', 'store', 'hero', (1080, 1920)),
    ('pluie-de-feu.jpg', 'store', 'feu-4.4', (1080, 1920)),
    ('sommet.jpg', 'store', 'ciel', (1080, 1920)),
    ('large-matin.jpg', 'store-b', 'large', (2048, 1000)),
]


def tourner():
    nuit = json.load(open(show('nuit'), encoding='utf-8'))
    ids = [b['id'] for b in nuit['buildings'] if b['type'] in ('brickHouse', 'villa')][::3]
    run('store', [2160, 3840], [
        # 1. La cité au matin : la tour monte hors cadre, la ville remplit le bas, sous la légende.
        dict(name='hero', show=show('jour'), t=T, **at(0, 5, 12), dist=58, pitch=28, fov=50, yaw=-14),
        # 4. Le sommet de la tour en chantier, loin au-dessus du désert.
        dict(name='ciel', show=show('haut'), t=T, site=[.15, .3], x=0, z=0, y=85.2, dist=15, pitch=40, fov=50, wait=140),
        # 2. La pluie de feu, la nuit, sur la même cité.
        dict(name='feu', show=show('nuit'), t=NUIT, menace=.7, **at(0, 5, 13), dist=64, pitch=22, fov=50, yaw=-14,
             strike='fire', at=[4.4], ids=ids, lost=True)])
    # La bannière : la cité à droite, la place du texte à gauche.
    run('store-b', [3072, 1500], [
        dict(name='large', show=show('jour'), t=T, **at(-17, 3, 9), dist=62, pitch=21, fov=36)])


def poser():
    SRC.mkdir(parents=True, exist_ok=True)
    for nom, dos, vue, taille in POSES:
        im = Image.open(f'{D}/vues/{dos}/{vue}.png').convert('RGB').resize(taille, Image.LANCZOS)
        im.save(SRC / nom, quality=94)
        print(nom, im.size)


if __name__ == '__main__':
    args = sys.argv[1:] or ['tourner', 'poser']
    if 'tourner' in args:
        tourner()
    if 'poser' in args:
        poser()
