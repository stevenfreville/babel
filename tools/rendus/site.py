"""Les images de l'accueil du site (site/src/img), tournées dans la copie du jeu. Voir LISEZMOI.md.

python tools/rendus/site.py           tourne tout et pose les fichiers dans site/src/img
python tools/rendus/site.py poser     repose seulement les fichiers à partir des vues déjà tournées

Les cités : cites.py les prépare (rise, nuit, haut, debut). Teaser, pas spoiler : jamais la grande cité ici.
"""
import json
import pathlib
import sys

from PIL import Image

from lib import D, NUIT, T, at, run, show

SITE = pathlib.Path(__file__).resolve().parents[2] / 'site' / 'src' / 'img'


def tourner():
    nuit = json.load(open(show('nuit'), encoding='utf-8'))
    ids = [b['id'] for b in nuit['buildings'] if b['type'] in ('brickHouse', 'villa')][::3]
    # Les quatre moitiés (1,4:1) : plan serré, le sujet au centre, rien d'important dans le quart du haut.
    run('site', [2160, 1542], [
        dict(name='rise', show=show('rise'), t=T, **at(0, 3, 5.5), dist=47, pitch=38, fov=40, yaw=-18),
        dict(name='wake', show=show('nuit'), t=NUIT, **at(0, 4, 7.5), dist=44, pitch=13, fov=40, yaw=-14,
             menace=.8, approach=.85, phase='presage'),
        dict(name='empire', show=show('haut'), t=T, site=[.15, .3], x=0, z=0, y=85.3, dist=13, pitch=18, fov=44, wait=160),
        dict(name='strike', show=show('nuit'), t=NUIT, menace=.7, **at(0, 4, 7), dist=50, pitch=17, fov=40, yaw=-14,
             strike='fire', at=[4.4], ids=ids, lost=True),
    ])
    # La fin : le village de l'étage 3 sous un grand ciel. « proj » dit où tombe le haut de la tour : --tx, --ty
    # de .scene dans site/src/css/home.css (le pointillé d'or en part).
    run('site-m', [2160, 3000], [dict(name='start', show=show('debut'), t=T, **at(0, 0, 21), dist=118, pitch=13, fov=40, proj=['top'])])
    run('site-w', [3840, 2160], [dict(name='start-wide', show=show('debut'), t=T, **at(-18.3, 0, 19), dist=112, pitch=13, fov=40,
                                      proj=['top'])])
    # Le fond des images de partage (site/src/og.html) : la cité moyenne de jour, à droite, le calme à gauche.
    run('site-og', [3840, 2160], [dict(name='partage', show=show('jour'), t=T, **at(-20, 2, 13), dist=78, pitch=17, fov=40)])


def poser():
    def webp(vue, nom, taille, q=90):
        im = Image.open(f'{D}/vues/{vue}.png').convert('RGB').resize(taille, Image.LANCZOS)
        im.save(SITE / f'{nom}.webp', 'WEBP', quality=q, method=6)
        print(nom, im.size, (SITE / f'{nom}.webp').stat().st_size // 1024, 'Ko')

    for nom, vue in [('rise', 'site/rise'), ('wake', 'site/wake'), ('empire', 'site/empire'), ('strike', 'site/strike-4.4')]:
        webp(vue, nom, (1080, 771))
    webp('site-m/start', 'start', (1080, 1500))
    webp('site-w/start-wide', 'start-wide', (1920, 1080))
    webp('site-og/partage', 'partage', (1920, 1080))


if __name__ == '__main__':
    if sys.argv[1:] != ['poser']:
        tourner()
    poser()
